import Foundation
import Testing
@testable import Milestone

@MainActor
struct StoreTests {
    let fileURL = URL.temporaryDirectory.appending(path: "\(UUID().uuidString)/store.json")

    @Test func stateSurvivesSaveAndLoad() {
        let store = Store(fileURL: fileURL)
        let car = Vehicle(name: "Red car", kind: .car)
        store.save(car)
        store.add(journey(on: ukDate(2026, 11, 3), miles: 10, classification: nil))
        store.driverName = "Kris"
        store.reportRecipient = "bills@example.com"
        store.markReportSent(for: Month(year: 2026, month: 10))
        store.hasCompletedOnboarding = true

        let loaded = Store(fileURL: fileURL)
        #expect(loaded.journeys == store.journeys)
        #expect(loaded.vehicles == [car])
        #expect(loaded.driverName == "Kris")
        #expect(loaded.reportRecipient == "bills@example.com")
        #expect(loaded.sentMonths == [Month(year: 2026, month: 10)])
        #expect(loaded.hasCompletedOnboarding)
    }

    @Test func newJourneyGetsTheDefaultVehicleAndJourneysAreNewestFirst() {
        let store = Store(fileURL: fileURL)
        let car = Vehicle(name: "Red car", kind: .car)
        let van = Vehicle(name: "Van", kind: .van)
        store.save(car)
        store.save(van)
        store.add(journey(on: ukDate(2026, 11, 3), miles: 10, classification: nil))
        #expect(store.journeys[0].vehicleID == car.id)
        store.defaultVehicleID = van.id
        store.add(journey(on: ukDate(2026, 11, 4), miles: 10, classification: nil))
        #expect(store.journeys[0].vehicleID == van.id)
        #expect(store.journeys[0].start > store.journeys[1].start)
    }

    @Test func classifyAsBusinessGivesAClaim() {
        let store = Store(fileURL: fileURL)
        store.save(Vehicle(name: "Red car", kind: .car))
        store.add(journey(on: ukDate(2026, 11, 3), miles: 10, classification: nil))
        #expect(store.claims.isEmpty)
        store.classify(store.journeys[0], as: .business)
        #expect(store.claims[store.journeys[0].id]?.amount == Decimal(string: "5.50"))
        store.classify(store.journeys[0], as: .personal)
        #expect(store.claims.isEmpty)
    }

    @Test func routeSurvivesSaveAndLoadAndIsDeletedWithItsJourney() {
        let store = Store(fileURL: fileURL)
        let route = [RoutePoint(latitude: 53.801, longitude: -1.549), RoutePoint(latitude: 53.96, longitude: -1.087)]
        store.add(journey(on: ukDate(2026, 11, 3), miles: 10, classification: nil), route: route)
        store.add(journey(on: ukDate(2026, 11, 4), miles: 10, classification: nil))
        let withRoute = store.journeys[1]
        #expect(Store(fileURL: fileURL).route(for: withRoute) == route)
        #expect(store.route(for: store.journeys[0]).isEmpty)
        store.delete(withRoute)
        #expect(store.route(for: withRoute).isEmpty)
    }

    @Test func vehicleWithJourneysCannotBeDeleted() {
        let store = Store(fileURL: fileURL)
        let car = Vehicle(name: "Red car", kind: .car)
        let van = Vehicle(name: "Van", kind: .van)
        store.save(car)
        store.save(van)
        store.add(journey(on: ukDate(2026, 11, 3), miles: 10, classification: nil))
        store.delete(car)
        store.delete(van)
        #expect(store.vehicles == [car])
    }
}
