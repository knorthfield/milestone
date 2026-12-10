import Foundation
import Testing
@testable import Milestone

/// Makes samples each second along a line to the north from Leeds.
struct Route {
    private(set) var samples: [LocationSample] = []
    private var time = ukDate(2026, 6, 1, hour: 9)
    private var metresNorth = 0.0

    mutating func move(seconds: Int, speed: Double) {
        for _ in 0..<seconds {
            time += 1
            metresNorth += speed
            samples.append(LocationSample(time: time, latitude: 53.8 + metresNorth / 111_195, longitude: -1.55,
                                          speed: speed, accuracy: 10))
        }
    }

    mutating func addBadFix() {
        samples.append(LocationSample(time: time, latitude: 54.5, longitude: -1.55, speed: 0, accuracy: 500))
    }

    func journeys() -> [Journey] {
        journeysWithRoutes().map(\.journey)
    }

    func journeysWithRoutes() -> [(journey: Journey, route: [RoutePoint])] {
        var detector = JourneyDetector()
        return samples.compactMap { detector.add($0) }
    }
}

struct JourneyDetectorTests {
    @Test func driveThenLongStopGivesOneJourney() throws {
        var route = Route()
        route.move(seconds: 60, speed: 0)
        route.move(seconds: 600, speed: 15)
        route.move(seconds: 360, speed: 0)
        let journeys = route.journeys()
        let journey = try #require(journeys.first)
        #expect(journeys.count == 1)
        #expect(abs(journey.distanceMetres - 9000) < 50)
        // The journey starts at the last stopped sample and ends at the last movement.
        #expect(journey.start == route.samples[59].time)
        #expect(journey.end == route.samples[659].time)
        #expect(journey.classification == nil)
    }

    @Test func stopAtTrafficLightsDoesNotDivideTheJourney() {
        var route = Route()
        route.move(seconds: 300, speed: 15)
        route.move(seconds: 120, speed: 0)
        route.move(seconds: 300, speed: 15)
        route.move(seconds: 360, speed: 0)
        let journeys = route.journeys()
        #expect(journeys.count == 1)
        #expect(abs((journeys.first?.distanceMetres ?? 0) - 9000) < 50)
    }

    @Test func twoDrivesWithALongStopGiveTwoJourneys() {
        var route = Route()
        route.move(seconds: 300, speed: 15)
        route.move(seconds: 360, speed: 0)
        route.move(seconds: 200, speed: 20)
        route.move(seconds: 360, speed: 0)
        let journeys = route.journeys()
        #expect(journeys.count == 2)
        #expect(abs((journeys.last?.distanceMetres ?? 0) - 4000) < 50)
    }

    @Test func walkGivesNoJourney() {
        var route = Route()
        route.move(seconds: 1200, speed: 1.4)
        route.move(seconds: 360, speed: 0)
        #expect(route.journeys().isEmpty)
    }

    @Test func fixWithBadAccuracyIsIgnored() {
        var route = Route()
        route.move(seconds: 300, speed: 15)
        route.addBadFix()
        route.move(seconds: 300, speed: 15)
        route.move(seconds: 360, speed: 0)
        #expect(abs((route.journeys().first?.distanceMetres ?? 0) - 9000) < 50)
    }

    @Test func veryShortDriveIsDiscarded() {
        var route = Route()
        route.move(seconds: 30, speed: 10)
        route.move(seconds: 360, speed: 0)
        #expect(route.journeys().isEmpty)
    }

    @Test func finishEndsADriveInProgress() {
        var detector = JourneyDetector()
        var route = Route()
        route.move(seconds: 300, speed: 15)
        for sample in route.samples { #expect(detector.add(sample) == nil) }
        #expect(detector.isDriving)
        #expect(abs((detector.finish()?.journey.distanceMetres ?? 0) - 4500) < 50)
        #expect(!detector.isDriving)
    }

    @Test func detectorSurvivesSaveAndLoad() throws {
        var detector = JourneyDetector()
        var route = Route()
        route.move(seconds: 300, speed: 15)
        for sample in route.samples { _ = detector.add(sample) }
        var loaded = try JSONDecoder().decode(JourneyDetector.self, from: JSONEncoder().encode(detector))
        let result = loaded.finish()
        let finished = try #require(result)
        #expect(abs(finished.journey.distanceMetres - 4500) < 50)
        #expect(finished.route.count == 76)
    }

    @Test func routeGoesFromTheStartToTheEndWithSpacedPoints() throws {
        var route = Route()
        route.move(seconds: 60, speed: 0)
        route.move(seconds: 600, speed: 15)
        route.move(seconds: 360, speed: 0)
        let (journey, points) = try #require(route.journeysWithRoutes().first)
        #expect(points.first == RoutePoint(latitude: journey.startPlace.latitude, longitude: journey.startPlace.longitude))
        #expect(points.last == RoutePoint(latitude: journey.endPlace.latitude, longitude: journey.endPlace.longitude))
        // 9,000 m with a point each 60 m (the first sample at 15 m/s that is 50 m or more away).
        #expect(points.count == 151)
        let metresBetweenPoints = zip(points, points.dropFirst()).map { ($1.latitude - $0.latitude) * 111_195 }
        #expect(metresBetweenPoints.allSatisfy { $0 >= 49 })
    }

    @Test func secondJourneyDoesNotContainTheRouteOfTheFirst() {
        var route = Route()
        route.move(seconds: 300, speed: 15)
        route.move(seconds: 360, speed: 0)
        route.move(seconds: 200, speed: 20)
        route.move(seconds: 360, speed: 0)
        let routes = route.journeysWithRoutes().map(\.route)
        #expect(routes.count == 2)
        #expect(routes[1].first?.latitude ?? 0 >= routes[0].last?.latitude ?? 0)
    }
}
