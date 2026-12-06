import SwiftUI

@main
struct MilestoneApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @State private var store: Store
    @State private var recorder: LocationRecorder
    @State private var notifier = ReportNotifier()

    init() {
        let store = ProcessInfo.processInfo.arguments.contains("-demoData") ? DemoData.store() : Store()
        let recorder = LocationRecorder(store: store)
        // iOS can start the app in the background, with no window, when the phone moves.
        recorder.start()
        // For screenshots: open the report of the month before this one.
        if ProcessInfo.processInfo.arguments.contains("-demoReport") {
            let lastMonth = MileageRates.ukCalendar.date(byAdding: .month, value: -1, to: .now)!
            _notifier = State(initialValue: { let notifier = ReportNotifier(); notifier.openedMonth = Month(of: lastMonth); return notifier }())
        }
        _store = State(initialValue: store)
        _recorder = State(initialValue: recorder)
    }

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                if store.hasCompletedOnboarding {
                    JourneyListView()
                } else {
                    OnboardingView()
                }
            }
            .environment(store)
            .environment(recorder)
            .environment(notifier)
        }
        .onChange(of: scenePhase) {
            if scenePhase == .active { recorder.start() }
        }
    }
}
