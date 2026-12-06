import Foundation

private let ukLocale = Locale(identifier: "en_GB")

extension Decimal {
    /// For example "£13.26".
    var pounds: String { formatted(.currency(code: "GBP").locale(ukLocale)) }

    /// For example "24.1 mi".
    var milesText: String { formatted(.number.precision(.fractionLength(1)).locale(ukLocale)) + " mi" }
}

extension Journey {
    /// For example "Tue 3 Nov, 09:14".
    var startText: String {
        var style = Date.FormatStyle().weekday(.abbreviated).day().month(.abbreviated).hour().minute()
        style.locale = ukLocale
        style.timeZone = MileageRates.ukCalendar.timeZone
        return start.formatted(style)
    }

    /// For example "Leeds → York".
    var routeText: String {
        "\(startPlace.name.isEmpty ? "Unknown place" : startPlace.name) → \(endPlace.name.isEmpty ? "Unknown place" : endPlace.name)"
    }
}

extension MileageRates.Claim {
    /// For example "55p" or "55p / 25p".
    var rateText: String { parts.map { "\($0.pencePerMile)p" }.joined(separator: " / ") }
}
