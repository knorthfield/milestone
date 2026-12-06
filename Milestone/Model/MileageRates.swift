import Foundation

/// The HMRC approved mileage rates.
/// Source: gov.uk "Travel — mileage and fuel rates and allowances", updated 21 May 2026.
enum MileageRates {
    /// The claim for one business journey.
    struct Claim: Equatable {
        struct Part: Equatable {
            var miles: Decimal
            var pencePerMile: Int
        }

        /// Two parts when the journey crosses the 10,000-mile band.
        var parts: [Part]

        var miles: Decimal { parts.reduce(0) { $0 + $1.miles } }

        /// In pounds, rounded to the penny.
        var amount: Decimal {
            var exact = parts.reduce(Decimal(0)) { $0 + $1.miles * Decimal($1.pencePerMile) } / 100
            var rounded = Decimal()
            NSDecimalRound(&rounded, &exact, 2, .plain)
            return rounded
        }
    }

    static let bandMiles: Decimal = 10_000

    static let ukCalendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/London")!
        return calendar
    }()

    /// The year in which the tax year of `date` starts. The tax year starts on 6 April.
    static func taxYear(of date: Date) -> Int {
        let parts = ukCalendar.dateComponents([.year, .month, .day], from: date)
        let isBeforeSixthOfApril = parts.month! < 4 || (parts.month! == 4 && parts.day! < 6)
        return isBeforeSixthOfApril ? parts.year! - 1 : parts.year!
    }

    /// The rate in pence for a mile, below or above the 10,000-mile band.
    static func pencePerMile(for kind: Vehicle.Kind, taxYear: Int, aboveBand: Bool) -> Int {
        switch kind {
        case .car, .van:
            if aboveBand { 25 } else if taxYear >= 2026 { 55 } else { 45 }
        case .motorcycle: 24
        case .bicycle: 20
        }
    }

    /// The claim for each business journey, by journey ID.
    /// The band counts the miles of all cars and vans together, in date order, for each tax year.
    /// A journey with an unknown vehicle counts as a car.
    static func claims(for journeys: [Journey], vehicles: [Vehicle]) -> [Journey.ID: Claim] {
        let kinds = Dictionary(uniqueKeysWithValues: vehicles.map { ($0.id, $0.kind) })
        var bandMilesUsed: [Int: Decimal] = [:]
        var claims: [Journey.ID: Claim] = [:]
        let business = journeys.filter { $0.classification == .business }.sorted { $0.start < $1.start }
        for journey in business {
            let kind = journey.vehicleID.flatMap { kinds[$0] } ?? .car
            let year = taxYear(of: journey.start)
            let miles = journey.miles
            guard kind.usesTenThousandMileBand else {
                let rate = pencePerMile(for: kind, taxYear: year, aboveBand: false)
                claims[journey.id] = Claim(parts: [.init(miles: miles, pencePerMile: rate)])
                continue
            }
            let used = bandMilesUsed[year, default: 0]
            let milesBelowBand = min(miles, max(0, bandMiles - used))
            let milesAboveBand = miles - milesBelowBand
            var parts: [Claim.Part] = []
            if milesBelowBand > 0 {
                parts.append(.init(miles: milesBelowBand,
                                   pencePerMile: pencePerMile(for: kind, taxYear: year, aboveBand: false)))
            }
            if milesAboveBand > 0 {
                parts.append(.init(miles: milesAboveBand,
                                   pencePerMile: pencePerMile(for: kind, taxYear: year, aboveBand: true)))
            }
            claims[journey.id] = Claim(parts: parts)
            bandMilesUsed[year] = used + miles
        }
        return claims
    }
}
