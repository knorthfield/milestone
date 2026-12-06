import MessageUI
import PDFKit
import SwiftUI

/// The PDF report of one month, with the buttons to send it.
struct ReportView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    let month: Month
    @State private var isShowingMail = false

    var body: some View {
        let report = store.report(for: month)
        let data = ReportPDF.data(for: report, driverName: store.driverName)
        PDFPreview(data: data)
            .ignoresSafeArea(edges: .bottom)
            .navigationTitle(month.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ShareLink(item: PDFFile(data: data, name: ReportPDF.fileName(for: month)),
                          preview: SharePreview(ReportPDF.fileName(for: month)))
            }
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 12) {
                    if MFMailComposeViewController.canSendMail() {
                        Button { isShowingMail = true } label: {
                            Label("Send by email", systemImage: "envelope.fill")
                                .foregroundStyle(.white).frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.glassProminent)
                        .controlSize(.large)
                    } else {
                        Text("Mail is not set up on this iPhone. Use the share button, then mark the report as sent.")
                            .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    }
                    if store.sentMonths.contains(month) {
                        Label("Sent", systemImage: "checkmark.circle.fill").foregroundStyle(.secondary)
                    } else {
                        Button("Mark as sent") {
                            store.markReportSent(for: month)
                            dismiss()
                        }
                    }
                }
                .padding()
                .frame(maxWidth: .infinity)
                .background(.bar)
            }
            .sheet(isPresented: $isShowingMail) {
                MailComposer(recipient: store.reportRecipient,
                             subject: store.driverName.isEmpty ? "Mileage claim, \(month.title)" : "Mileage claim, \(month.title), \(store.driverName)",
                             body: "Business mileage for \(month.title): \(report.totalMiles.milesText), \(report.totalAmount.pounds). The report is attached.",
                             attachment: data, attachmentName: ReportPDF.fileName(for: month)) { wasSent in
                    isShowingMail = false
                    if wasSent {
                        store.markReportSent(for: month)
                        dismiss()
                    }
                }
                .ignoresSafeArea()
            }
    }
}

private struct PDFFile: Transferable {
    let data: Data
    let name: String

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .pdf) { $0.data }
            .suggestedFileName { $0.name }
    }
}

private struct PDFPreview: UIViewRepresentable {
    let data: Data

    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        return view
    }

    func updateUIView(_ view: PDFView, context: Context) {
        view.document = PDFDocument(data: data)
    }
}

/// The system Mail screen, already filled in. The driver must tap Send.
private struct MailComposer: UIViewControllerRepresentable {
    let recipient: String
    let subject: String
    let body: String
    let attachment: Data
    let attachmentName: String
    let onFinish: (_ wasSent: Bool) -> Void

    func makeUIViewController(context: Context) -> MFMailComposeViewController {
        let controller = MFMailComposeViewController()
        controller.mailComposeDelegate = context.coordinator
        if !recipient.isEmpty { controller.setToRecipients([recipient]) }
        controller.setSubject(subject)
        controller.setMessageBody(body, isHTML: false)
        controller.addAttachmentData(attachment, mimeType: "application/pdf", fileName: attachmentName)
        return controller
    }

    func updateUIViewController(_ controller: MFMailComposeViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(onFinish: onFinish) }

    final class Coordinator: NSObject, MFMailComposeViewControllerDelegate {
        let onFinish: (Bool) -> Void

        init(onFinish: @escaping (Bool) -> Void) { self.onFinish = onFinish }

        func mailComposeController(_ controller: MFMailComposeViewController,
                                   didFinishWith result: MFMailComposeResult, error: Error?) {
            onFinish(result == .sent)
        }
    }
}
