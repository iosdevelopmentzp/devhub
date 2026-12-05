import Foundation
import Testing
@testable import DevHubPresentation

@Suite struct PullRequestDetailsLayoutTests {
    @Test(arguments: [
        (CGFloat(1200), CGFloat(760)),
        (788, 760),
        (720, 692),
        (640, 612),
        (440, 412),
        (20, 0),
    ])
    func theColumnLosesThePaddingAndKeepsItsMaximum(width: CGFloat, column: CGFloat) {
        #expect(PullRequestDetailsLayout.columnWidth(forWidth: width, padding: 14, maxColumnWidth: 760) == column)
    }

    @Test(arguments: [
        (CGFloat(760), false),
        (692, false),
        (660, false),
        (659, true),
        (612, true),
        (412, true),
        (0, true),
    ])
    func theAttentionLineStacksInANarrowColumn(column: CGFloat, stacks: Bool) {
        #expect(PullRequestDetailsLayout.stacksAttention(width: column) == stacks)
    }
}
