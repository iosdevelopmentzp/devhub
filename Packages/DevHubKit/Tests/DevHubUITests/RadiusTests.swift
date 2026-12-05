import CoreGraphics
import Testing
@testable import DevHubUI

@Suite struct RadiusTests {
    @Test func cardsAndBubblesAreRounderThanControls() {
        #expect(Radius.card == 12)
        #expect(Radius.bubble == 12)
        #expect(Radius.row == 8)
        #expect(Radius.control == 7)
        #expect(Radius.small == 6)
    }
}
