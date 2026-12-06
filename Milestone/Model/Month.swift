import Foundation

/// A calendar month in UK time.
struct Month: Hashable, Codable, Comparable {
    var year: Int
    var month: Int

    init(year: Int, month: Int) {
        self.year = year
        self.month = month
    }

    init(of date: Date) {
        let parts = MileageRates.ukCalendar.dateComponents([.year, .month], from: date)
        self.init(year: parts.year!, month: parts.month!)
    }

    static func < (left: Month, right: Month) -> Bool {
        (left.year, left.month) < (right.year, right.month)
    }

    var next: Month {
        month == 12 ? Month(year: year + 1, month: 1) : Month(year: year, month: month + 1)
    }

    /// For example "November 2026".
    var title: String {
        let firstDay = MileageRates.ukCalendar.date(from: DateComponents(year: year, month: month, day: 1))!
        var style = Date.FormatStyle().month(.wide).year()
        style.timeZone = MileageRates.ukCalendar.timeZone
        style.locale = Locale(identifier: "en_GB")
        return firstDay.formatted(style)
    }
}
