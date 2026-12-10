import Foundation

/// Example data for the simulator: start the app with the argument `-demoData`.
@MainActor
enum DemoData {
    static func store() -> Store {
        let store = Store(fileURL: URL.temporaryDirectory.appending(path: "demo-\(UUID().uuidString).json"))
        let car = Vehicle(name: "Red car", kind: .car)
        store.save(car)
        store.save(Vehicle(name: "Brompton", kind: .bicycle))
        store.driverName = "Sam Driver"
        store.reportRecipient = "bills@example.com"
        store.hasCompletedOnboarding = true

        let places: [Journey.Place] = [
            .init(latitude: 53.801, longitude: -1.549, name: "Leeds"),
            .init(latitude: 53.960, longitude: -1.087, name: "York"),
            .init(latitude: 53.992, longitude: -1.541, name: "Harrogate"),
            .init(latitude: 53.795, longitude: -1.752, name: "Bradford"),
        ]
        // A point on the road between Leeds and each other place, so that the map shows a route.
        let roadPoints: [Int: RoutePoint] = [
            1: RoutePoint(latitude: 53.884, longitude: -1.262),
            2: RoutePoint(latitude: 53.900, longitude: -1.512),
            3: RoutePoint(latitude: 53.812, longitude: -1.663),
        ]
        let calendar = MileageRates.ukCalendar
        let startOfThisMonth = calendar.dateInterval(of: .month, for: .now)!.start
        // Day offsets from the start of this month. Negative days are in the month before.
        let trips: [(day: Int, hour: Int, from: Int, to: Int, miles: Double, classification: Journey.Classification?, purpose: String)] = [
            (-26, 8, 0, 1, 24.1, .business, "Client meeting"),
            (-26, 17, 1, 0, 24.3, .business, "Client meeting"),
            (-19, 9, 0, 2, 16.8, .business, "Site visit"),
            (-19, 15, 2, 0, 16.9, .business, "Site visit"),
            (-12, 10, 0, 3, 9.2, .personal, ""),
            (-5, 8, 0, 1, 24.0, .business, "Training day"),
            (-5, 18, 1, 0, 24.4, .business, "Training day"),
            (1, 9, 0, 2, 16.7, .business, "Site visit"),
            (1, 16, 2, 0, 17.0, nil, ""),
            (3, 11, 0, 3, 9.4, nil, ""),
        ]
        for trip in trips {
            let start = calendar.date(byAdding: DateComponents(day: trip.day, hour: trip.hour, minute: 14), to: startOfThisMonth)!
            let route = [places[trip.from], places[trip.to]].map { RoutePoint(latitude: $0.latitude, longitude: $0.longitude) }
            store.add(Journey(start: start, end: start.addingTimeInterval(trip.miles * 110),
                              startPlace: places[trip.from], endPlace: places[trip.to],
                              distanceMetres: trip.miles * 1609.344, classification: trip.classification,
                              vehicleID: car.id, purpose: trip.purpose),
                      route: [route[0], roadPoints[max(trip.from, trip.to)]!, route[1]])
        }
        return store
    }
}
