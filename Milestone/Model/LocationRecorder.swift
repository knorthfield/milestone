import CoreLocation
import CoreMotion
import MapKit
import Observation

/// Records drives in the background. This is the only type that uses CoreLocation and CoreMotion.
///
/// When the phone is parked, only significant-location-change monitoring is on: it uses little
/// power, and iOS starts the app again after iOS closed it. When the phone moves, GPS updates go
/// to `JourneyDetector` until the drive ends.
@MainActor @Observable
final class LocationRecorder: NSObject, CLLocationManagerDelegate {
    /// GPS stays on for this time after a wake, to see if a drive starts.
    static let watchDuration: TimeInterval = 180

    private(set) var authorizationStatus: CLAuthorizationStatus

    private let store: Store
    private let manager = CLLocationManager()
    private let motionManager = CMMotionActivityManager()
    private let detectorFileURL: URL
    private var detector: JourneyDetector
    private var watchStart: Date?
    private var lastDetectorSave = Date.distantPast
    private var unfinishedJourneys = 0

    init(store: Store, detectorFileURL: URL = URL.applicationSupportDirectory.appending(path: "detector.json")) {
        self.store = store
        self.detectorFileURL = detectorFileURL
        detector = (try? Data(contentsOf: detectorFileURL))
            .flatMap { try? JSONDecoder().decode(JourneyDetector.self, from: $0) } ?? JourneyDetector()
        authorizationStatus = manager.authorizationStatus
        super.init()
        manager.delegate = self
        manager.activityType = .automotiveNavigation
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.pausesLocationUpdatesAutomatically = false
    }

    var canRecordInBackground: Bool { authorizationStatus == .authorizedAlways }

    /// Asks for location access (While Using, then Always) and motion access.
    func requestPermissions() {
        if authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        } else {
            manager.requestAlwaysAuthorization()
        }
        if CMMotionActivityManager.isActivityAvailable() {
            motionManager.queryActivityStarting(from: .now, to: .now, to: .main) { _, _ in }
        }
    }

    /// Call at app start and each time the app comes to the front.
    func start() {
        guard authorizationStatus == .authorizedAlways || authorizationStatus == .authorizedWhenInUse else { return }
        manager.startMonitoringSignificantLocationChanges()
        startWatching()
        Task { await fillMissingPlaceNames() }
    }

    private func startWatching() {
        guard watchStart == nil else { return }
        watchStart = .now
        manager.allowsBackgroundLocationUpdates = canRecordInBackground
        manager.startUpdatingLocation()
    }

    private func stopWatchingIfIdle() {
        guard let watchStart, !detector.isDriving, unfinishedJourneys == 0,
              Date.now.timeIntervalSince(watchStart) >= Self.watchDuration else { return }
        self.watchStart = nil
        manager.stopUpdatingLocation()
        detector = JourneyDetector()
        try? FileManager.default.removeItem(at: detectorFileURL)
    }

    private func receive(_ samples: [LocationSample]) {
        startWatching()
        for sample in samples {
            if let (journey, route) = detector.add(sample) {
                finish(journey, route: route)
            }
        }
        if detector.isDriving, Date.now.timeIntervalSince(lastDetectorSave) >= 60 {
            lastDetectorSave = .now
            try? JSONEncoder().encode(detector).write(to: detectorFileURL, options: .atomic)
        }
        stopWatchingIfIdle()
    }

    /// Saves the journey immediately, then checks the travel mode and finds the place names.
    /// GPS stays on until this is complete, because iOS suspends the app when GPS stops.
    private func finish(_ journey: Journey, route: [RoutePoint]) {
        store.add(journey, route: route)
        try? FileManager.default.removeItem(at: detectorFileURL)
        watchStart = .now
        unfinishedJourneys += 1
        Task {
            defer { unfinishedJourneys -= 1 }
            guard var journey = store.journeys.first(where: { $0.id == journey.id }) else { return }
            switch await travelMode(from: journey.start, to: journey.end) {
            case .onFoot:
                store.delete(journey)
                return
            case .cycling:
                // A ride is a journey only for a driver who has a bicycle.
                guard let bicycle = store.vehicles.first(where: { $0.kind == .bicycle }) else {
                    store.delete(journey)
                    return
                }
                journey.vehicleID = bicycle.id
            case .automotive, nil:
                break
            }
            journey.startPlace.name = await placeName(for: journey.startPlace)
            journey.endPlace.name = await placeName(for: journey.endPlace)
            store.update(journey)
        }
    }

    private func travelMode(from start: Date, to end: Date) async -> TravelMode? {
        guard CMMotionActivityManager.isActivityAvailable() else { return nil }
        let segments: [TravelMode.Segment] = await withCheckedContinuation { continuation in
            motionManager.queryActivityStarting(from: start, to: end, to: .main) { activities, _ in
                continuation.resume(returning: (activities ?? []).filter { $0.confidence != .low }.map { activity in
                    let mode: TravelMode? = if activity.automotive { .automotive }
                        else if activity.cycling { .cycling }
                        else if activity.walking || activity.running { .onFoot }
                        else { nil }
                    return TravelMode.Segment(start: activity.startDate, mode: mode)
                })
            }
        }
        return TravelMode.dominant(in: segments, from: start, to: end)
    }

    /// The short address of a place, or "" when the lookup fails (for example with no network).
    private func placeName(for place: Journey.Place) async -> String {
        let location = CLLocation(latitude: place.latitude, longitude: place.longitude)
        guard let request = MKReverseGeocodingRequest(location: location),
              let item = try? await request.mapItems.first else { return "" }
        return item.address?.shortAddress ?? item.addressRepresentations?.cityName ?? item.name ?? ""
    }

    private func fillMissingPlaceNames() async {
        for var journey in store.journeys where journey.startPlace.name.isEmpty || journey.endPlace.name.isEmpty {
            if journey.startPlace.name.isEmpty { journey.startPlace.name = await placeName(for: journey.startPlace) }
            if journey.endPlace.name.isEmpty { journey.endPlace.name = await placeName(for: journey.endPlace) }
            store.update(journey)
        }
    }

    // MARK: CLLocationManagerDelegate

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let samples = locations.map {
            LocationSample(time: $0.timestamp, latitude: $0.coordinate.latitude, longitude: $0.coordinate.longitude,
                           speed: $0.speed, accuracy: $0.horizontalAccuracy)
        }
        MainActor.assumeIsolated { receive(samples) }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        MainActor.assumeIsolated {
            authorizationStatus = status
            // iOS shows the "Always" question only after "While Using" is allowed.
            if status == .authorizedWhenInUse { self.manager.requestAlwaysAuthorization() }
            start()
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {}
}
