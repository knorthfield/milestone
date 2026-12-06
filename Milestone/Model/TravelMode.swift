import Foundation

/// How the phone moved, from CoreMotion.
enum TravelMode: Equatable {
    case automotive, cycling, onFoot

    /// One CoreMotion activity. It continues until the next segment starts.
    struct Segment {
        var start: Date
        var mode: TravelMode?
    }

    /// The mode with the most time between `start` and `end`. nil when there is no motion data.
    static func dominant(in segments: [Segment], from start: Date, to end: Date) -> TravelMode? {
        var seconds: [TravelMode: TimeInterval] = [:]
        let segments = segments.sorted { $0.start < $1.start }
        for (index, segment) in segments.enumerated() {
            guard let mode = segment.mode else { continue }
            let segmentEnd = index + 1 < segments.count ? segments[index + 1].start : end
            let overlap = min(segmentEnd, end).timeIntervalSince(max(segment.start, start))
            if overlap > 0 { seconds[mode, default: 0] += overlap }
        }
        return seconds.max { $0.value < $1.value }?.key
    }
}

extension TravelMode: Hashable {}
