import Foundation
import Testing
@testable import DevHubPresentation

@Suite struct PullRequestsToolbarFitTests {
    @Test(arguments: [
        (CGFloat(1200), true, false),
        (860, true, false),
        (859, false, false),
        (720, false, false),
        (700, false, false),
        (699, false, true),
        (640, false, true),
    ])
    func labelsFoldFirstThenTheButtonsGetASecondRow(width: CGFloat, showsLabels: Bool, hasActionRow: Bool) {
        let fit = PullRequestsToolbarFit.fit(forWidth: width)

        #expect(fit.showsMenuLabels == showsLabels)
        #expect(fit.hasActionRow == hasActionRow)
    }
}
