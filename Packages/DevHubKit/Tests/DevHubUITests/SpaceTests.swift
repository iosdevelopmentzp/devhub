import CoreGraphics
import Testing
@testable import DevHubUI

@Suite struct SpaceTests {
    @Test func stepsGrowByFourPoints() {
        #expect([Space.xs, Space.s, Space.m, Space.l] == [4, 8, 12, 16])
        #expect(Space.xl == 24)
    }

    @Test func gutterAndColumnWidthsMatchTheDesign() {
        #expect(Space.gutter == 14)
        #expect(Space.contentMaxWidth == 880)
        #expect(Space.readingMaxWidth == 680)
    }
}
