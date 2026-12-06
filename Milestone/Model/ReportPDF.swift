import UIKit

/// Draws a monthly report as an A4 PDF.
enum ReportPDF {
    static let pageSize = CGSize(width: 595, height: 842)
    static let margin: CGFloat = 36
    static let rowHeight: CGFloat = 30
    static let rowsOnFirstPage = 20
    static let rowsOnLaterPages = 23
    /// The totals need the space of this many rows after the last journey.
    static let totalsRows = 3

    /// For example "Mileage 2026-11.pdf".
    static func fileName(for month: Month) -> String {
        "Mileage \(month.year)-\(month.month < 10 ? "0" : "")\(month.month).pdf"
    }

    static func pageCount(lineCount: Int) -> Int {
        let rows = lineCount + totalsRows
        return rows <= rowsOnFirstPage ? 1 : 1 + Int((Double(rows - rowsOnFirstPage) / Double(rowsOnLaterPages)).rounded(.up))
    }

    private struct Column {
        var title: String
        var x: CGFloat
        var width: CGFloat
        var alignment: NSTextAlignment = .left
    }

    private static let columns = [
        Column(title: "Date", x: 36, width: 52),
        Column(title: "Journey and purpose", x: 92, width: 226),
        Column(title: "Vehicle", x: 324, width: 78),
        Column(title: "Miles", x: 406, width: 44, alignment: .right),
        Column(title: "Rate", x: 454, width: 50, alignment: .right),
        Column(title: "Amount", x: 508, width: 51, alignment: .right),
    ]

    static func data(for report: MonthlyReport, driverName: String) -> Data {
        let pages = pageCount(lineCount: report.lines.count)
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(origin: .zero, size: pageSize))
        return renderer.pdfData { context in
            var nextLine = 0
            for page in 1...pages {
                context.beginPage()
                var y = margin
                if page == 1 {
                    draw("Mileage claim", in: CGRect(x: margin, y: y, width: 523, height: 30), font: .boldSystemFont(ofSize: 22))
                    y += 32
                    let subtitle = driverName.isEmpty ? report.month.title : "\(report.month.title) · \(driverName)"
                    draw(subtitle, in: CGRect(x: margin, y: y, width: 523, height: 20), font: .systemFont(ofSize: 13))
                    y += 34
                }
                for column in columns {
                    draw(column.title, in: CGRect(x: column.x, y: y, width: column.width, height: 14),
                         font: .boldSystemFont(ofSize: 9), alignment: column.alignment)
                }
                y += 16
                rule(at: y)
                y += 6

                var rowsLeft = page == 1 ? rowsOnFirstPage : rowsOnLaterPages
                while nextLine < report.lines.count, rowsLeft > 0 {
                    draw(report.lines[nextLine], at: y)
                    y += rowHeight
                    nextLine += 1
                    rowsLeft -= 1
                }
                if nextLine == report.lines.count, rowsLeft >= totalsRows {
                    drawTotals(of: report, at: y)
                    nextLine += 1   // The totals are drawn one time only.
                }
                draw("Page \(page) of \(pages) · HMRC approved mileage rates · Made with Milestone",
                     in: CGRect(x: margin, y: pageSize.height - margin - 10, width: 523, height: 12),
                     font: .systemFont(ofSize: 8), color: .darkGray)
            }
        }
    }

    private static func draw(_ line: MonthlyReport.Line, at y: CGFloat) {
        let journey = line.journey
        var dateStyle = Date.FormatStyle().day().month(.abbreviated)
        dateStyle.timeZone = MileageRates.ukCalendar.timeZone
        dateStyle.locale = Locale(identifier: "en_GB")
        let cells = [journey.start.formatted(dateStyle), journey.routeText, line.vehicleName,
                     line.claim.miles.milesText.replacingOccurrences(of: " mi", with: ""),
                     line.claim.rateText, line.claim.amount.pounds]
        for (column, text) in zip(columns, cells) {
            draw(text, in: CGRect(x: column.x, y: y, width: column.width, height: 13),
                 font: .systemFont(ofSize: 10), alignment: column.alignment)
        }
        draw(journey.purpose, in: CGRect(x: columns[1].x, y: y + 13, width: columns[1].width, height: 12),
             font: .systemFont(ofSize: 8.5), color: .darkGray)
    }

    private static func drawTotals(of report: MonthlyReport, at y: CGFloat) {
        rule(at: y)
        draw("Total", in: CGRect(x: columns[1].x, y: y + 8, width: columns[1].width, height: 14), font: .boldSystemFont(ofSize: 11))
        draw(report.totalMiles.milesText.replacingOccurrences(of: " mi", with: ""),
             in: CGRect(x: columns[3].x, y: y + 8, width: columns[3].width, height: 14),
             font: .boldSystemFont(ofSize: 11), alignment: .right)
        draw(report.totalAmount.pounds, in: CGRect(x: columns[4].x, y: y + 8, width: 105, height: 14),
             font: .boldSystemFont(ofSize: 11), alignment: .right)
        let taxYearText = "Car and van business miles in the tax year \(report.taxYear) to \(report.taxYear + 1), "
            + "to the end of \(report.month.title): \(report.bandMilesToDate.milesText.replacingOccurrences(of: " mi", with: ""))"
        draw(taxYearText, in: CGRect(x: margin, y: y + 34, width: 523, height: 12), font: .systemFont(ofSize: 9), color: .darkGray)
    }

    private static func rule(at y: CGFloat) {
        let path = UIBezierPath()
        path.move(to: CGPoint(x: margin, y: y))
        path.addLine(to: CGPoint(x: pageSize.width - margin, y: y))
        UIColor.lightGray.setStroke()
        path.lineWidth = 0.5
        path.stroke()
    }

    private static func draw(_ text: String, in rect: CGRect, font: UIFont, color: UIColor = .black,
                             alignment: NSTextAlignment = .left) {
        let style = NSMutableParagraphStyle()
        style.alignment = alignment
        style.lineBreakMode = .byTruncatingTail
        (text as NSString).draw(in: rect, withAttributes: [.font: font, .foregroundColor: color, .paragraphStyle: style])
    }
}
