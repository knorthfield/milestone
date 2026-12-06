import SwiftUI

/// The main screen: the drives to classify, then the classified drives by month.
struct JourneyListView: View {
    @Environment(Store.self) private var store
    @State private var selectedJourney: Journey?
    @State private var isShowingSettings = false

    private var unclassified: [Journey] {
        store.journeys.filter { $0.classification == nil }
    }

    private var classifiedByMonth: [(month: Month, journeys: [Journey])] {
        Dictionary(grouping: store.journeys.filter { $0.classification != nil }) { Month(of: $0.start) }
            .map { (month: $0.key, journeys: $0.value) }
            .sorted { $0.month > $1.month }
    }

    var body: some View {
        List {
            if !unclassified.isEmpty {
                Section("To classify") {
                    ForEach(unclassified) { journey in
                        JourneyRow(journey: journey) { selectedJourney = journey }
                    }
                }
            }
            ForEach(classifiedByMonth, id: \.month) { group in
                Section {
                    ForEach(group.journeys) { journey in
                        JourneyRow(journey: journey) { selectedJourney = journey }
                    }
                } header: {
                    MonthHeader(month: group.month, journeys: group.journeys)
                }
            }
        }
        .overlay {
            if store.journeys.isEmpty {
                ContentUnavailableView("No drives yet", systemImage: "car.fill",
                                       description: Text("Milestone records your drives automatically. Each drive appears here when it ends."))
            }
        }
        .navigationTitle("Drives")
        .toolbar {
            Button("Settings", systemImage: "gearshape") { isShowingSettings = true }
        }
        .navigationDestination(item: $selectedJourney) { JourneyDetailView(journey: $0) }
        .sheet(isPresented: $isShowingSettings) {
            NavigationStack { SettingsView() }
        }
    }
}

private struct MonthHeader: View {
    @Environment(Store.self) private var store
    let month: Month
    let journeys: [Journey]

    var body: some View {
        let claims = journeys.compactMap { store.claims[$0.id] }
        HStack {
            Text(month.title)
            Spacer()
            if !claims.isEmpty {
                Text("\(claims.reduce(0) { $0 + $1.miles }.milesText) · \(claims.reduce(0) { $0 + $1.amount }.pounds)")
            }
        }
    }
}

private struct JourneyRow: View {
    @Environment(Store.self) private var store
    let journey: Journey
    let open: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(journey.routeText).font(.headline)
                    Text("\(journey.startText) · \(journey.miles.milesText)")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer()
                switch journey.classification {
                case .business:
                    Text(store.claims[journey.id]?.amount.pounds ?? "").font(.headline).monospacedDigit()
                case .personal:
                    Text("Personal").font(.subheadline).foregroundStyle(.secondary)
                case nil:
                    EmptyView()
                }
            }
            .contentShape(Rectangle())
            .onTapGesture(perform: open)

            if journey.classification == nil {
                HStack(spacing: 12) {
                    Button { store.classify(journey, as: .personal) } label: {
                        Label("Personal", systemImage: "house.fill").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glass)
                    Button { store.classify(journey, as: .business) } label: {
                        Label("Business", systemImage: "briefcase.fill").foregroundStyle(.white).frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glassProminent)
                }
                .controlSize(.large)
            }
        }
        .padding(.vertical, 4)
        .alignmentGuide(.listRowSeparatorLeading) { _ in 0 }
        .swipeActions(edge: .trailing) {
            if journey.classification != .business {
                Button("Business", systemImage: "briefcase.fill") { store.classify(journey, as: .business) }
                    .tint(.accentColor)
            }
            if journey.classification != .personal {
                Button("Personal", systemImage: "house.fill") { store.classify(journey, as: .personal) }
                    .tint(.gray)
            }
        }
        .accessibilityElement(children: .contain)
    }
}
