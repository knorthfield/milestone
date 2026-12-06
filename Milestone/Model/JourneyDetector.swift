import Foundation

/// One location fix. Speed is in metres per second and is negative when unknown.
struct LocationSample: Codable, Equatable {
    var time: Date
    var latitude: Double
    var longitude: Double
    var speed: Double
    var accuracy: Double

    func distance(to other: LocationSample) -> Double {
        let earthRadius = 6_371_000.0
        let latitude1 = latitude * .pi / 180, latitude2 = other.latitude * .pi / 180
        let deltaLatitude = latitude2 - latitude1
        let deltaLongitude = (other.longitude - longitude) * .pi / 180
        let a = sin(deltaLatitude / 2) * sin(deltaLatitude / 2)
            + cos(latitude1) * cos(latitude2) * sin(deltaLongitude / 2) * sin(deltaLongitude / 2)
        return 2 * earthRadius * asin(min(1, sqrt(a)))
    }

    var place: Journey.Place { .init(latitude: latitude, longitude: longitude) }
}

/// Finds drives in a stream of location samples.
/// It is Codable so that a drive in progress is not lost when iOS closes the app.
struct JourneyDetector: Codable {
    static let worstAccuracy = 50.0
    /// A drive starts after this many samples in sequence at driving speed.
    static let drivingSpeed = 5.0
    static let fastSamplesToStart = 3
    /// Below this speed the vehicle is stopped, and the start of the next drive moves to here.
    static let stoppedSpeed = 1.0
    /// A drive ends when the position stays in this radius for this time.
    static let stopRadius = 100.0
    static let stopDuration: TimeInterval = 300
    /// Smaller movements are GPS noise and add no distance.
    static let noiseDistance = 15.0
    static let shortestJourney = 0.3 * 1609.344

    private var start: LocationSample?
    private var lastCounted: LocationSample?
    private var stopAnchor: LocationSample?
    private var distance = 0.0
    private var fastSamples = 0
    private(set) var isDriving = false

    /// Gives a journey when this sample completes one.
    mutating func add(_ sample: LocationSample) -> Journey? {
        guard sample.accuracy >= 0, sample.accuracy <= Self.worstAccuracy else { return nil }
        guard start != nil, let lastCounted, let stopAnchor else {
            begin(at: sample)
            return nil
        }

        if !isDriving {
            if sample.speed > Self.drivingSpeed {
                fastSamples += 1
                isDriving = fastSamples >= Self.fastSamplesToStart
            } else {
                fastSamples = 0
                if sample.speed < Self.stoppedSpeed {
                    begin(at: sample)
                    return nil
                }
            }
        }

        if sample.distance(to: lastCounted) >= Self.noiseDistance {
            distance += sample.distance(to: lastCounted)
            self.lastCounted = sample
        }
        guard isDriving else { return nil }

        if sample.distance(to: stopAnchor) > Self.stopRadius {
            self.stopAnchor = sample
        } else if sample.time.timeIntervalSince(stopAnchor.time) >= Self.stopDuration {
            return finish()
        }
        return nil
    }

    /// Ends the drive in progress, for example when no more samples will come.
    mutating func finish() -> Journey? {
        defer { self = JourneyDetector() }
        guard isDriving, let start, let end = lastCounted, distance >= Self.shortestJourney else { return nil }
        return Journey(start: start.time, end: end.time, startPlace: start.place, endPlace: end.place,
                       distanceMetres: distance)
    }

    private mutating func begin(at sample: LocationSample) {
        start = sample
        lastCounted = sample
        stopAnchor = sample
        distance = 0
        fastSamples = 0
    }
}
