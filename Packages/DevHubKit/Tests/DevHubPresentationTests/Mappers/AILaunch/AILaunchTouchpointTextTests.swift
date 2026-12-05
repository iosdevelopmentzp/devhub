import Foundation
import Testing
import DevHubDomain
@testable import DevHubPresentation

@Suite struct AILaunchTouchpointTextTests {
    @Test(arguments: [
        (AILaunchTouchpoint.buildErrors, Int?.some(3), "Fix 3 errors"),
        (.buildErrors, 1, "Fix 1 error"),
        (.failedTests, 2, "Fix 2 tests"),
        (.reviewThreads, 2, "Fix 2 threads"),
        (.reviewThread, nil, "Fix this"),
        (.ciChecks, 4, "Investigate 4 jobs"),
        (.conflicts, nil, "Resolve conflicts"),
        (.crash, nil, "Fix crash"),
        (.review, nil, "Review with Claude"),
        (.session, nil, "Claude Code"),
    ])
    func labelsFollowTheADR(touchpoint: AILaunchTouchpoint, count: Int?, label: String) {
        #expect(AILaunchTouchpointText.label(touchpoint, count: count, tool: .claude) == label)
    }

    @Test func everyTouchpointHasATitleAndALaunchTitle() {
        for touchpoint in AILaunchTouchpoint.allCases {
            #expect(AILaunchTouchpointText.title(touchpoint).isEmpty == false)
            #expect(AILaunchTouchpointText.launchTitle(touchpoint, count: 2).isEmpty == false)
        }
    }

    @Test func failureTitlesNameTheStep() {
        #expect(AILaunchTouchpointText.failureTitle(AILaunchError.terminal(app: "cmux", message: "x")) == "Could not open cmux")
        #expect(AILaunchTouchpointText.failureTitle(AILaunchError.checkout("x")) == "Could not find the checkout")
        #expect(AILaunchTouchpointText.failureTitle(AILaunchError.prepare("x")) == "Could not prepare the session")
    }

    @Test func sourcesUseTheWordsOfSettings() {
        #expect([AILaunchPromptSource.builtIn, .global, .project, .user].map(AILaunchTouchpointText.source) == ["Built in", "Global", "Project", "Mine"])
    }
}
