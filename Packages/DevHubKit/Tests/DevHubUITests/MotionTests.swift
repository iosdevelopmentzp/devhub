import SwiftUI
import Testing
@testable import DevHubUI

@Suite struct MotionTests {
    @Test func movesAreShortAndSnappy() {
        #expect(Motion.fast == .snappy(duration: 0.15))
        #expect(Motion.fold == .snappy(duration: 0.18))
        #expect(Motion.standard == .snappy(duration: 0.22))
    }

    @Test func pulseIsSlowAndEven() {
        #expect(Motion.pulse == .easeInOut(duration: 0.9))
    }
}
