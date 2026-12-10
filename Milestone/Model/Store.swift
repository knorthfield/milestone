import Foundation
import Observation

/// The app's state: the journeys, the vehicles and the settings. Saved as JSON.
@MainActor @Observable
final class Store {
    private struct Saved: Codable {
        var journeys: [Journey] = []
        var vehicles: [Vehicle] = []
        var defaultVehicleID: Vehicle.ID?
        var driverName = ""
        var reportRecipient = ""
        var sentMonths: Set<Month> = []
        var notifiedMonths: Set<Month> = []
        var scheduledReportMonth: Month?
        var hasCompletedOnboarding = false
    }

    /// Newest first.
    private(set) var journeys: [Journey]
    private(set) var vehicles: [Vehicle]
    /// The claim for each business journey.
    private(set) var claims: [Journey.ID: MileageRates.Claim] = [:]
    private(set) var sentMonths: Set<Month>
    /// The months for which the "report is ready" notification was shown.
    var notifiedMonths: Set<Month> { didSet { save() } }
    /// The month for which that notification is scheduled for the first day of the next month.
    var scheduledReportMonth: Month? { didSet { save() } }
    var defaultVehicleID: Vehicle.ID? { didSet { save() } }
    var driverName: String { didSet { save() } }
    var reportRecipient: String { didSet { save() } }
    var hasCompletedOnboarding: Bool { didSet { save() } }

    private let fileURL: URL
    /// The folder with the driven route of each journey, one file for each journey.
    private let routesFolderURL: URL

    init(fileURL: URL = URL.applicationSupportDirectory.appending(path: "store.json")) {
        self.fileURL = fileURL
        routesFolderURL = fileURL.deletingLastPathComponent().appending(path: "\(fileURL.lastPathComponent)-routes")
        let saved = (try? Data(contentsOf: fileURL)).flatMap { try? JSONDecoder().decode(Saved.self, from: $0) } ?? Saved()
        journeys = saved.journeys
        vehicles = saved.vehicles
        defaultVehicleID = saved.defaultVehicleID
        driverName = saved.driverName
        reportRecipient = saved.reportRecipient
        sentMonths = saved.sentMonths
        notifiedMonths = saved.notifiedMonths
        scheduledReportMonth = saved.scheduledReportMonth
        hasCompletedOnboarding = saved.hasCompletedOnboarding
        claims = MileageRates.claims(for: journeys, vehicles: vehicles)
    }

    private func save() {
        claims = MileageRates.claims(for: journeys, vehicles: vehicles)
        let saved = Saved(journeys: journeys, vehicles: vehicles, defaultVehicleID: defaultVehicleID,
                          driverName: driverName, reportRecipient: reportRecipient, sentMonths: sentMonths,
                          notifiedMonths: notifiedMonths, scheduledReportMonth: scheduledReportMonth,
                          hasCompletedOnboarding: hasCompletedOnboarding)
        try? FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? JSONEncoder().encode(saved).write(to: fileURL, options: .atomic)
    }

    // MARK: Journeys

    /// Adds a new journey. A journey with no vehicle gets the default vehicle.
    /// The route is not part of the journey: it stays in its own file.
    func add(_ journey: Journey, route: [RoutePoint] = []) {
        var journey = journey
        journey.vehicleID = journey.vehicleID ?? defaultVehicle?.id
        if !route.isEmpty {
            try? FileManager.default.createDirectory(at: routesFolderURL, withIntermediateDirectories: true)
            try? JSONEncoder().encode(route).write(to: routeFileURL(for: journey), options: .atomic)
        }
        journeys.append(journey)
        journeys.sort { $0.start > $1.start }
        save()
    }

    func update(_ journey: Journey) {
        guard let index = journeys.firstIndex(where: { $0.id == journey.id }) else { return }
        journeys[index] = journey
        save()
    }

    func classify(_ journey: Journey, as classification: Journey.Classification?) {
        var journey = journey
        journey.classification = classification
        update(journey)
    }

    func delete(_ journey: Journey) {
        journeys.removeAll { $0.id == journey.id }
        try? FileManager.default.removeItem(at: routeFileURL(for: journey))
        save()
    }

    /// The driven route, or no points for a journey that was recorded without a route.
    func route(for journey: Journey) -> [RoutePoint] {
        (try? Data(contentsOf: routeFileURL(for: journey)))
            .flatMap { try? JSONDecoder().decode([RoutePoint].self, from: $0) } ?? []
    }

    private func routeFileURL(for journey: Journey) -> URL {
        routesFolderURL.appending(path: "\(journey.id.uuidString).json")
    }

    // MARK: Vehicles

    var defaultVehicle: Vehicle? {
        vehicles.first { $0.id == defaultVehicleID } ?? vehicles.first
    }

    func vehicle(for journey: Journey) -> Vehicle? {
        vehicles.first { $0.id == journey.vehicleID }
    }

    /// Adds the vehicle, or replaces the vehicle with the same ID.
    func save(_ vehicle: Vehicle) {
        if let index = vehicles.firstIndex(where: { $0.id == vehicle.id }) {
            vehicles[index] = vehicle
        } else {
            vehicles.append(vehicle)
        }
        save()
    }

    /// A vehicle with journeys cannot be deleted, because its journeys need its rate.
    func canDelete(_ vehicle: Vehicle) -> Bool {
        !journeys.contains { $0.vehicleID == vehicle.id }
    }

    func delete(_ vehicle: Vehicle) {
        guard canDelete(vehicle) else { return }
        vehicles.removeAll { $0.id == vehicle.id }
        if defaultVehicleID == vehicle.id { defaultVehicleID = nil }
        save()
    }

    // MARK: Reports

    func report(for month: Month) -> MonthlyReport {
        MonthlyReport(month: month, journeys: journeys, vehicles: vehicles)
    }

    func readyMonths(now: Date = .now) -> [Month] {
        MonthlyReport.readyMonths(journeys: journeys, sentMonths: sentMonths, now: now)
    }

    func markReportSent(for month: Month) {
        sentMonths.insert(month)
        save()
    }
}
