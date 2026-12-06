import Foundation
import Testing
@testable import Milestone

@Test func appTargetLoads() {
    #expect(Bundle.main.bundleIdentifier != nil)
}
