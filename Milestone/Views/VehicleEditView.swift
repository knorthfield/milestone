import SwiftUI

/// Add or change a vehicle. The type selects the HMRC rate; the name is free text.
struct VehicleEditView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State var vehicle: Vehicle
    let isNew: Bool

    var body: some View {
        Form {
            Section {
                Picker("Type", selection: $vehicle.kind) {
                    ForEach(Vehicle.Kind.allCases) { kind in
                        Label(kind.title, systemImage: kind.symbolName).tag(kind)
                    }
                }
                .pickerStyle(.inline)
                .labelsHidden()
            } header: {
                Text("Type")
            } footer: {
                Text(rateDescription)
            }
            Section {
                TextField("For example \"Red car\" or the registration", text: $vehicle.name)
            } header: {
                Text("Name")
            }
        }
        .navigationTitle(isNew ? "Add vehicle" : "Vehicle")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    vehicle.name = vehicle.name.trimmingCharacters(in: .whitespaces)
                    if vehicle.name.isEmpty { vehicle.name = vehicle.kind.title }
                    store.save(vehicle)
                    dismiss()
                }
            }
        }
    }

    private var rateDescription: String {
        let year = MileageRates.taxYear(of: .now)
        let rate = MileageRates.pencePerMile(for: vehicle.kind, taxYear: year, aboveBand: false)
        if vehicle.kind.usesTenThousandMileBand {
            let rateAboveBand = MileageRates.pencePerMile(for: vehicle.kind, taxYear: year, aboveBand: true)
            return "HMRC rate: \(rate)p for each business mile for the first 10,000 miles in the tax year, then \(rateAboveBand)p. Cars and vans count together."
        }
        return "HMRC rate: \(rate)p for each business mile."
    }
}
