import MapKit
import SwiftUI

/// The map of one drive: the driven route with a dot at the start and a dot at the end.
/// A drive that was recorded without its route shows only the two dots.
struct JourneyMapView: View {
    @Environment(Store.self) private var store
    let journey: Journey
    var isInteractive = false
    /// nil until the route is read from its file.
    @State private var routeCoordinates: [CLLocationCoordinate2D]?

    var body: some View {
        ZStack {
            Color(.secondarySystemFill)
            if let routeCoordinates {
                map(with: routeCoordinates)
            }
        }
        .task(id: journey.id) {
            routeCoordinates = store.route(for: journey).map { .init(latitude: $0.latitude, longitude: $0.longitude) }
        }
        .accessibilityHidden(true)
    }

    private func map(with routeCoordinates: [CLLocationCoordinate2D]) -> some View {
        Map(initialPosition: .rect(visibleRect(for: routeCoordinates)), interactionModes: isInteractive ? .all : []) {
            if routeCoordinates.count >= 2 {
                MapPolyline(coordinates: routeCoordinates)
                    .stroke(.tint, style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
            }
            Annotation("Start", coordinate: journey.startPlace.coordinate) { Dot(color: .green) }
                .annotationTitles(.hidden)
            Annotation("End", coordinate: journey.endPlace.coordinate) { Dot(color: .red) }
                .annotationTitles(.hidden)
        }
    }

    /// The area that contains the route, the start and the end, with a margin.
    private func visibleRect(for routeCoordinates: [CLLocationCoordinate2D]) -> MKMapRect {
        let coordinates = routeCoordinates + [journey.startPlace.coordinate, journey.endPlace.coordinate]
        let rect = coordinates.reduce(MKMapRect.null) { $0.union(MKMapRect(origin: MKMapPoint($1), size: .init())) }
        let smallestMargin = 250 * MKMapPointsPerMeterAtLatitude(journey.startPlace.latitude)
        return rect.insetBy(dx: -max(rect.width * 0.15, smallestMargin), dy: -max(rect.height * 0.15, smallestMargin))
    }
}

private struct Dot: View {
    let color: Color

    var body: some View {
        Circle().fill(color).stroke(.white, lineWidth: 2).frame(width: 12, height: 12)
    }
}

private extension Journey.Place {
    var coordinate: CLLocationCoordinate2D { .init(latitude: latitude, longitude: longitude) }
}
