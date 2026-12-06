import Foundation
import Testing
@testable import Milestone

/// A date in UK time.
func ukDate(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12) -> Date {
    MileageRates.ukCalendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
}

func journey(on start: Date, miles: Double, vehicle: Vehicle? = nil,
             classification: Journey.Classification? = .business) -> Journey {
    Journey(start: start, end: start.addingTimeInterval(1800),
            startPlace: .init(latitude: 53.8, longitude: -1.55), endPlace: .init(latitude: 53.96, longitude: -1.08),
            distanceMetres: miles * 1609.344, classification: classification, vehicleID: vehicle?.id)
}

struct MileageRatesTests {
    let car = Vehicle(name: "Red car", kind: .car)
    let van = Vehicle(name: "Van", kind: .van)
    let motorcycle = Vehicle(name: "Bike", kind: .motorcycle)
    let bicycle = Vehicle(name: "Brompton", kind: .bicycle)

    @Test func taxYearStartsOnSixthOfApril() {
        #expect(MileageRates.taxYear(of: ukDate(2026, 4, 5, hour: 23)) == 2025)
        #expect(MileageRates.taxYear(of: ukDate(2026, 4, 6, hour: 0)) == 2026)
        #expect(MileageRates.taxYear(of: ukDate(2027, 1, 1)) == 2026)
    }

    @Test func carRateIs45pBeforeApril2026And55pFromThen() {
        let before = journey(on: ukDate(2026, 4, 5), miles: 10, vehicle: car)
        let after = journey(on: ukDate(2026, 4, 6), miles: 10, vehicle: car)
        let claims = MileageRates.claims(for: [before, after], vehicles: [car])
        #expect(claims[before.id]?.amount == Decimal(string: "4.50"))
        #expect(claims[after.id]?.amount == Decimal(string: "5.50"))
    }

    @Test func milesAreRoundedToOneDecimalPlace() {
        let trip = journey(on: ukDate(2026, 6, 1), miles: 24.14, vehicle: car)
        let claim = MileageRates.claims(for: [trip], vehicles: [car])[trip.id]
        #expect(claim?.miles == Decimal(string: "24.1"))
        #expect(claim?.amount == Decimal(string: "13.26"))   // 24.1 x 55p = 1325.5p
    }

    @Test func bandCountsCarsAndVansTogether() {
        let first = journey(on: ukDate(2026, 5, 1), miles: 6000, vehicle: car)
        let second = journey(on: ukDate(2026, 6, 1), miles: 3990, vehicle: van)
        let crossing = journey(on: ukDate(2026, 7, 1), miles: 30, vehicle: car)
        let above = journey(on: ukDate(2026, 8, 1), miles: 10, vehicle: van)
        // The input is not in date order.
        let claims = MileageRates.claims(for: [above, crossing, second, first], vehicles: [car, van])
        #expect(claims[crossing.id]?.parts == [.init(miles: 10, pencePerMile: 55), .init(miles: 20, pencePerMile: 25)])
        #expect(claims[crossing.id]?.amount == Decimal(string: "10.50"))
        #expect(claims[above.id]?.amount == Decimal(string: "2.50"))
    }

    @Test func bandStartsAgainInANewTaxYear() {
        let lastYear = journey(on: ukDate(2027, 4, 5), miles: 10_000, vehicle: car)
        let thisYear = journey(on: ukDate(2027, 4, 6), miles: 10, vehicle: car)
        let claims = MileageRates.claims(for: [lastYear, thisYear], vehicles: [car])
        #expect(claims[thisYear.id]?.amount == Decimal(string: "5.50"))
    }

    @Test func motorcyclesAndBicyclesHaveOneRateAndDoNotUseTheBand() {
        let ride = journey(on: ukDate(2026, 5, 1), miles: 12_000, vehicle: motorcycle)
        let cycle = journey(on: ukDate(2026, 5, 2), miles: 10, vehicle: bicycle)
        let drive = journey(on: ukDate(2026, 5, 3), miles: 10, vehicle: car)
        let claims = MileageRates.claims(for: [ride, cycle, drive], vehicles: [car, motorcycle, bicycle])
        #expect(claims[ride.id]?.amount == 2880)
        #expect(claims[cycle.id]?.amount == 2)
        #expect(claims[drive.id]?.amount == Decimal(string: "5.50"))
    }

    @Test func personalAndUnclassifiedJourneysHaveNoClaim() {
        let personal = journey(on: ukDate(2026, 5, 1), miles: 10, vehicle: car, classification: .personal)
        let unclassified = journey(on: ukDate(2026, 5, 2), miles: 10, vehicle: car, classification: nil)
        #expect(MileageRates.claims(for: [personal, unclassified], vehicles: [car]).isEmpty)
    }

    @Test func journeyWithUnknownVehicleCountsAsCar() {
        let trip = journey(on: ukDate(2026, 5, 1), miles: 10)
        #expect(MileageRates.claims(for: [trip], vehicles: [])[trip.id]?.amount == Decimal(string: "5.50"))
    }
}
