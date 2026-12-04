import CoreGraphics
import Foundation
import Testing
@testable import DevHubUI

@Suite struct HintCenterTests {
    @Test func theFirstHintWaitsOneSecond() {
        let center = HintCenter()

        #expect(center.delay == .seconds(1))
    }

    @Test func aHintWhileAnotherIsVisibleWaitsSixtyMilliseconds() {
        let center = HintCenter()

        center.show(Hint(id: UUID(), text: "git push", frame: .zero))

        #expect(center.delay == .milliseconds(60))
    }

    @Test func aHintRightAfterTheLastOneHidWaitsSixtyMilliseconds() {
        let center = HintCenter()
        let id = UUID()
        center.show(Hint(id: id, text: "git push", frame: .zero))

        center.hide(id: id)

        #expect(center.delay == .milliseconds(60))
    }
}
