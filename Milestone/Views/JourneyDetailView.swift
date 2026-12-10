import SwiftUI

/// One drive: change the classification, the vehicle and the purpose, or delete the drive.
struct JourneyDetailView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State var journey: Journey
    @State private var isConfirmingDelete = false

    var body: some View {
        Form {
            Section {
                JourneyMapView(journey: journey, isInteractive: true)
                    .frame(height: 240)
                    .listRowInsets(EdgeInsets())
            }
            Section {
                LabeledContent("From", value: journey.startPlace.name.isEmpty ? "Unknown place" : journey.startPlace.name)
                LabeledContent("To", value: journey.endPlace.name.isEmpty ? "Unknown place" : journey.endPlace.name)
                LabeledContent("Start", value: journey.startText)
                LabeledContent("Duration", value: Duration.seconds(journey.end.timeIntervalSince(journey.start))
                    .formatted(.units(allowed: [.hours, .minutes], width: .abbreviated)))
                LabeledContent("Distance", value: journey.miles.milesText)
                if let claim = store.claims[journey.id] {
                    LabeledContent("Rate", value: claim.rateText)
                    LabeledContent("Claim", value: claim.amount.pounds)
                }
            }
            Section {
                Picker("Type", selection: $journey.classification) {
                    Text("Not set").tag(Journey.Classification?.none)
                    Text("Personal").tag(Journey.Classification?.some(.personal))
                    Text("Business").tag(Journey.Classification?.some(.business))
                }
                .pickerStyle(.segmented)
                Picker("Vehicle", selection: $journey.vehicleID) {
                    ForEach(store.vehicles) { vehicle in
                        Label(vehicle.name, systemImage: vehicle.kind.symbolName).tag(Vehicle.ID?.some(vehicle.id))
                    }
                }
                if journey.classification == .business {
                    TextField("Purpose, for example \"Client meeting\"", text: $journey.purpose)
                }
            }
            Section {
                Button("Delete drive", role: .destructive) { isConfirmingDelete = true }
            }
        }
        .navigationTitle("Drive")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: journey) { store.update(journey) }
        .confirmationDialog("Delete this drive?", isPresented: $isConfirmingDelete, titleVisibility: .visible) {
            Button("Delete drive", role: .destructive) {
                store.delete(journey)
                dismiss()
            }
        }
    }
}
