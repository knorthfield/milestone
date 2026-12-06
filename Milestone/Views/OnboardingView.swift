import SwiftUI

/// The first screen: the first vehicle and the permissions.
struct OnboardingView: View {
    @Environment(Store.self) private var store
    @Environment(LocationRecorder.self) private var recorder
    @Environment(ReportNotifier.self) private var notifier
    @State private var vehicle = Vehicle(name: "", kind: .car)

    var body: some View {
        Form {
            Section {
                Text("Milestone records each drive automatically. You then mark each drive as personal or business.")
            }
            Section {
                Picker("Type", selection: $vehicle.kind) {
                    ForEach(Vehicle.Kind.allCases) { kind in
                        Label(kind.title, systemImage: kind.symbolName).tag(kind)
                    }
                }
                TextField("Name, for example \"Red car\"", text: $vehicle.name)
            } header: {
                Text("Your vehicle")
            } footer: {
                Text("The type selects the HMRC rate. You can add more vehicles in Settings.")
            }
            Section {
                Label("Location: select \"Always Allow\", so that drives are recorded when the app is closed.", systemImage: "location.fill")
                Label("Motion: tells a drive from a walk.", systemImage: "figure.walk.motion")
                Label("Notifications: tell you when a monthly report is ready.", systemImage: "bell.fill")
            } header: {
                Text("Permissions")
            } footer: {
                Text("Your drives stay on this iPhone.")
            }
        }
        .navigationTitle("Milestone")
        .safeAreaInset(edge: .bottom) {
            Button {
                vehicle.name = vehicle.name.trimmingCharacters(in: .whitespaces)
                if vehicle.name.isEmpty { vehicle.name = vehicle.kind.title }
                store.save(vehicle)
                store.hasCompletedOnboarding = true
                recorder.requestPermissions()
                notifier.requestPermission()
            } label: {
                Text("Continue").frame(maxWidth: .infinity)
            }
            .buttonStyle(.glassProminent)
            .controlSize(.large)
            .padding()
        }
    }
}
