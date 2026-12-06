import Foundation

/// A vehicle that the driver owns. The kind selects the HMRC rate; the name is free text.
struct Vehicle: Codable, Identifiable, Equatable {
    enum Kind: String, Codable, CaseIterable, Identifiable {
        case car, van, motorcycle, bicycle

        var id: Self { self }

        var title: String {
            switch self {
            case .car: "Car"
            case .van: "Van"
            case .motorcycle: "Motorcycle"
            case .bicycle: "Bicycle"
            }
        }

        var symbolName: String {
            switch self {
            case .car: "car.fill"
            case .van: "box.truck.fill"
            case .motorcycle: "motorcycle.fill"
            case .bicycle: "bicycle"
            }
        }

        /// Cars and vans share the 10,000-mile band.
        var usesTenThousandMileBand: Bool { self == .car || self == .van }
    }

    var id = UUID()
    var name: String
    var kind: Kind
}
