import Foundation
import PDFKit
import Testing
@testable import Milestone

struct MonthlyReportTests {
    let car = Vehicle(name: "Red car", kind: .car)
    let bicycle = Vehicle(name: "Brompton", kind: .bicycle)
    let november = Month(year: 2026, month: 11)

    @Test func monthIsReadyWhenItIsPastAndCompleteAndNotSent() {
        let business = journey(on: ukDate(2026, 11, 3), miles: 10, vehicle: car)
        let personal = journey(on: ukDate(2026, 11, 4), miles: 10, vehicle: car, classification: .personal)
        let complete = [business, personal]
        #expect(MonthlyReport.readyMonths(journeys: complete, sentMonths: [], now: ukDate(2026, 12, 1, hour: 0)) == [november])
        // The month is not over.
        #expect(MonthlyReport.readyMonths(journeys: complete, sentMonths: [], now: ukDate(2026, 11, 30, hour: 23)).isEmpty)
        // The report is sent.
        #expect(MonthlyReport.readyMonths(journeys: complete, sentMonths: [november], now: ukDate(2026, 12, 1)).isEmpty)
        // A journey is not classified.
        let unclassified = journey(on: ukDate(2026, 11, 5), miles: 10, vehicle: car, classification: nil)
        #expect(MonthlyReport.readyMonths(journeys: complete + [unclassified], sentMonths: [], now: ukDate(2026, 12, 1)).isEmpty)
        // There is no business journey.
        #expect(MonthlyReport.readyMonths(journeys: [personal], sentMonths: [], now: ukDate(2026, 12, 1)).isEmpty)
    }

    @Test func readyMonthsAreOldestFirst() {
        let journeys = [journey(on: ukDate(2026, 11, 3), miles: 10), journey(on: ukDate(2026, 9, 3), miles: 10)]
        #expect(MonthlyReport.readyMonths(journeys: journeys, sentMonths: [], now: ukDate(2026, 12, 1))
                == [Month(year: 2026, month: 9), november])
    }

    @Test func reportHasTheBusinessJourneysOfTheMonthAndTheTaxYearMiles() {
        let journeys = [
            journey(on: ukDate(2026, 4, 2), miles: 500, vehicle: car),    // the tax year before
            journey(on: ukDate(2026, 10, 9), miles: 100, vehicle: car),
            journey(on: ukDate(2026, 11, 20), miles: 24.1, vehicle: car),
            journey(on: ukDate(2026, 11, 3), miles: 10, vehicle: bicycle),
            journey(on: ukDate(2026, 11, 4), miles: 99, vehicle: car, classification: .personal),
            journey(on: ukDate(2026, 12, 1), miles: 50, vehicle: car),
        ]
        let report = MonthlyReport(month: november, journeys: journeys, vehicles: [car, bicycle])
        #expect(report.lines.map(\.vehicleName) == ["Brompton", "Red car"])
        #expect(report.totalMiles == Decimal(string: "34.1"))
        #expect(report.totalAmount == Decimal(string: "15.26"))   // 10 x 20p + 24.1 x 55p
        #expect(report.taxYear == 2026)
        #expect(report.bandMilesToDate == Decimal(string: "124.1"))
    }

    @Test(arguments: [(1, 1), (17, 1), (18, 2), (40, 2), (41, 3)])
    func pdfHasTheCorrectPageCount(lineCount: Int, pages: Int) throws {
        let journeys = (0..<lineCount).map { journey(on: ukDate(2026, 11, 1 + $0 % 28, hour: 8 + $0 / 28), miles: 12, vehicle: car) }
        let report = MonthlyReport(month: november, journeys: journeys, vehicles: [car])
        let document = try #require(PDFDocument(data: ReportPDF.data(for: report, driverName: "Sam Driver")))
        #expect(document.pageCount == pages)
        let text = try #require(document.string)
        #expect(text.contains("November 2026"))
        #expect(text.contains("Sam Driver"))
        #expect(text.contains(report.totalAmount.pounds))
    }

    @Test func fileNameHasTheYearAndTheMonth() {
        #expect(ReportPDF.fileName(for: Month(year: 2026, month: 3)) == "Mileage 2026-03.pdf")
    }
}
