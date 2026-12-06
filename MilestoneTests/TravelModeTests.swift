import Foundation
import Testing
@testable import Milestone

struct TravelModeTests {
    let start = ukDate(2026, 6, 1, hour: 9)

    @Test func modeWithTheMostTimeWins() {
        let segments: [TravelMode.Segment] = [
            .init(start: start.addingTimeInterval(-600), mode: .onFoot),   // 0 s in the interval, then 60 s
            .init(start: start.addingTimeInterval(60), mode: .automotive), // 500 s
            .init(start: start.addingTimeInterval(560), mode: nil),        // stationary
            .init(start: start.addingTimeInterval(580), mode: .onFoot),    // 20 s
        ]
        #expect(TravelMode.dominant(in: segments, from: start, to: start.addingTimeInterval(600)) == .automotive)
    }

    @Test func noMotionDataGivesNoMode() {
        #expect(TravelMode.dominant(in: [], from: start, to: start.addingTimeInterval(600)) == nil)
        #expect(TravelMode.dominant(in: [.init(start: start, mode: nil)], from: start, to: start.addingTimeInterval(600)) == nil)
    }
}
