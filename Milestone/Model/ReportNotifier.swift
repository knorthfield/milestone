import Observation
import UserNotifications

/// Shows the "report is ready" notification, and opens the report when the driver taps it.
@MainActor @Observable
final class ReportNotifier: NSObject, UNUserNotificationCenterDelegate {
    /// The month of the notification that the driver tapped.
    var openedMonth: Month?

    private let center = UNUserNotificationCenter.current()

    override init() {
        super.init()
        center.delegate = self
    }

    func requestPermission() {
        center.requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    /// Call when the journeys change and when the app starts.
    ///
    /// The app cannot run code at the end of a month. Thus, when the current month is complete, the
    /// notification is scheduled for the first day of the next month. A month that becomes complete
    /// after it ended gets the notification immediately.
    func update(for store: Store, now: Date = .now) {
        let currentMonth = Month(of: now)
        if MonthlyReport.isComplete(currentMonth, journeys: store.journeys) {
            var fireDate = DateComponents(year: currentMonth.next.year, month: currentMonth.next.month, day: 1, hour: 9)
            fireDate.timeZone = MileageRates.ukCalendar.timeZone
            add(for: currentMonth, trigger: UNCalendarNotificationTrigger(dateMatching: fireDate, repeats: false))
            if store.scheduledReportMonth != currentMonth { store.scheduledReportMonth = currentMonth }
        } else if store.scheduledReportMonth == currentMonth {
            center.removePendingNotificationRequests(withIdentifiers: [identifier(for: currentMonth)])
            store.scheduledReportMonth = nil
        }

        for month in store.readyMonths(now: now) where !store.notifiedMonths.contains(month) {
            // The scheduled notification for this month is shown, or will be on the first day.
            if month != store.scheduledReportMonth { add(for: month, trigger: nil) }
            store.notifiedMonths.insert(month)
        }
    }

    private func identifier(for month: Month) -> String { "report-\(month.year)-\(month.month)" }

    private func add(for month: Month, trigger: UNNotificationTrigger?) {
        let content = UNMutableNotificationContent()
        content.title = "Your \(month.title) mileage report is ready"
        content.body = "Tap to check it and send it."
        content.sound = .default
        content.userInfo = ["year": month.year, "month": month.month]
        center.add(UNNotificationRequest(identifier: identifier(for: month), content: content, trigger: trigger))
    }

    // MARK: UNUserNotificationCenterDelegate

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            didReceive response: UNNotificationResponse) async {
        let userInfo = response.notification.request.content.userInfo
        guard let year = userInfo["year"] as? Int, let month = userInfo["month"] as? Int else { return }
        await MainActor.run { openedMonth = Month(year: year, month: month) }
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }
}
