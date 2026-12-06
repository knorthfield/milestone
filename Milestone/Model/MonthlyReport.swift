import Foundation

/// The business journeys of one month, with their claims.
struct MonthlyReport {
    struct Line {
        var journey: Journey
        var vehicleName: String
        var claim: MileageRates.Claim
    }

    var month: Month
    /// Oldest first.
    var lines: [Line]
    /// The tax year of the last journey, as the year in which it starts.
    var taxYear: Int
    /// Car and van business miles from the start of that tax year to the end of the month.
    var bandMilesToDate: Decimal

    var totalMiles: Decimal { lines.reduce(0) { $0 + $1.claim.miles } }
    var totalAmount: Decimal { lines.reduce(0) { $0 + $1.claim.amount } }

    init(month: Month, journeys: [Journey], vehicles: [Vehicle]) {
        self.month = month
        let claims = MileageRates.claims(for: journeys, vehicles: vehicles)
        let business = journeys.filter { claims[$0.id] != nil }.sorted { $0.start < $1.start }
        let vehicle = { (journey: Journey) in vehicles.first { $0.id == journey.vehicleID } }
        lines = business.filter { Month(of: $0.start) == month }.map {
            Line(journey: $0, vehicleName: vehicle($0)?.name ?? "", claim: claims[$0.id]!)
        }
        let taxYear = lines.last.map { MileageRates.taxYear(of: $0.journey.start) } ?? month.year
        self.taxYear = taxYear
        bandMilesToDate = business
            .filter { MileageRates.taxYear(of: $0.start) == taxYear && Month(of: $0.start) <= month }
            .filter { (vehicle($0)?.kind ?? .car).usesTenThousandMileBand }
            .reduce(0) { $0 + $1.miles }
    }

    /// A month is complete when it has a business journey and no journey that is not classified.
    static func isComplete(_ month: Month, journeys: [Journey]) -> Bool {
        let inMonth = journeys.filter { Month(of: $0.start) == month }
        return inMonth.contains { $0.classification == .business } && !inMonth.contains { $0.classification == nil }
    }

    /// The complete months before the month of `now` that are not sent. Oldest first.
    static func readyMonths(journeys: [Journey], sentMonths: Set<Month>, now: Date) -> [Month] {
        let currentMonth = Month(of: now)
        return Set(journeys.map { Month(of: $0.start) })
            .filter { $0 < currentMonth && !sentMonths.contains($0) && isComplete($0, journeys: journeys) }
            .sorted()
    }
}
