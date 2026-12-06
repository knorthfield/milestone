import SwiftUI

@main
struct MilestoneApp: App {
    @State private var store = ProcessInfo.processInfo.arguments.contains("-demoData") ? DemoData.store() : Store()

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                JourneyListView()
            }
            .environment(store)
        }
    }
}
