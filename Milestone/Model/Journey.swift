import Foundation

/// One drive, from the first movement to the last.
struct Journey: Codable, Identifiable, Equatable {
    enum Classification: String, Codable {
        case personal, business
    }

    struct Place: Codable, Equatable {
        var latitude: Double
        var longitude: Double
        /// Empty until the place name is found.
        var name = ""
    }

    var id = UUID()
    var start: Date
    var end: Date
    var startPlace: Place
    var endPlace: Place
    var distanceMetres: Double
    /// nil until the driver classifies the journey.
    var classification: Classification?
    var vehicleID: Vehicle.ID?
    var purpose = ""

    /// The distance in miles, rounded to 0.1. Claims use this value.
    var miles: Decimal {
        var exact = Decimal(distanceMetres / 1609.344)
        var rounded = Decimal()
        NSDecimalRound(&rounded, &exact, 1, .plain)
        return rounded
    }
}
