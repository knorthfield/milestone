import SwiftUI

struct SettingsView: View {
    @Environment(Store.self) private var store
    @Environment(LocationRecorder.self) private var recorder
    @Environment(\.openURL) private var openURL
    @Environment(\.dismiss) private var dismiss
    @State private var editedVehicle: Vehicle?
    @State private var isAddingVehicle = false

    var body: some View {
        @Bindable var store = store
        Form {
            if !recorder.canRecordInBackground {
                Section {
                    Label("Milestone cannot record drives when it is closed. In Settings, set Location to \"Always\".",
                          systemImage: "exclamationmark.triangle.fill")
                    Button("Open Settings") { openURL(URL(string: UIApplication.openSettingsURLString)!) }
                }
            }
            Section {
                ForEach(store.vehicles) { vehicle in
                    Button { editedVehicle = vehicle } label: {
                        HStack {
                            Label(vehicle.name, systemImage: vehicle.kind.symbolName)
                            Spacer()
                            if vehicle.id == store.defaultVehicle?.id {
                                Text("New drives").font(.subheadline).foregroundStyle(.secondary)
                            }
                        }
                    }
                    .tint(.primary)
                    .swipeActions(edge: .trailing) {
                        if store.canDelete(vehicle) {
                            Button("Delete", systemImage: "trash", role: .destructive) { store.delete(vehicle) }
                        }
                        if vehicle.id != store.defaultVehicle?.id {
                            Button("New drives", systemImage: "checkmark") { store.defaultVehicleID = vehicle.id }
                                .tint(.accentColor)
                        }
                    }
                }
                Button("Add vehicle", systemImage: "plus") { isAddingVehicle = true }
            } header: {
                Text("Vehicles")
            } footer: {
                Text("New drives use the vehicle marked \"New drives\". Swipe a vehicle to change this. You can delete a vehicle only when no drive uses it.")
            }
            Section {
                TextField("Your name", text: $store.driverName)
                    .textContentType(.name)
                TextField("Send reports to (email address)", text: $store.reportRecipient)
                    .textContentType(.emailAddress)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            } header: {
                Text("Monthly report")
            } footer: {
                Text("When a month is over and all its drives are marked, Milestone makes a PDF report. You send it by email with one tap.")
            }
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") { dismiss() }
            }
        }
        .sheet(item: $editedVehicle) { vehicle in
            NavigationStack { VehicleEditView(vehicle: vehicle, isNew: false) }
        }
        .sheet(isPresented: $isAddingVehicle) {
            NavigationStack { VehicleEditView(vehicle: Vehicle(name: "", kind: .car), isNew: true) }
        }
    }
}
