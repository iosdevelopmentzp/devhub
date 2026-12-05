import Testing
@testable import DevHubUI

@Suite struct AILaunchStateTests {
    @Test(arguments: [
        (AILaunchState.ready, true),
        (.preparing(progress: "Opening cmux…"), false),
        (.sessionExists(label: "Resume in Claude", shortLabel: "Resume"), true),
        (.unavailable(reason: "claude is not installed"), false)
    ])
    func onlyReadyAndSessionTakeAClick(state: AILaunchState, expected: Bool) {
        #expect(state.isInteractive == expected)
    }

    @Test(arguments: [
        (AILaunchState.ready, AILaunchButtonForm.full, "Fix 3 errors"),
        (.ready, .short, "Fix"),
        (.ready, .icon, ""),
        (.preparing(progress: "Opening cmux…"), .full, "Opening cmux…"),
        (.preparing(progress: "Opening cmux…"), .short, "Fix"),
        (.sessionExists(label: "Resume in Claude", shortLabel: "Resume"), .full, "Resume in Claude"),
        (.sessionExists(label: "Resume in Claude", shortLabel: "Resume"), .short, "Resume"),
        (.sessionExists(label: "Resume in Claude", shortLabel: "Resume"), .icon, ""),
        (.unavailable(reason: "claude is not installed"), .full, "Fix 3 errors"),
        (.unavailable(reason: "claude is not installed"), .short, "Fix")
    ])
    func titleByStateAndForm(state: AILaunchState, form: AILaunchButtonForm, expected: String) {
        #expect(state.title(label: "Fix 3 errors", shortLabel: "Fix", form: form) == expected)
    }

    @Test(arguments: [
        (AILaunchState.ready, AILaunchButtonForm.full, true),
        (.ready, .short, false),
        (.ready, .icon, false),
        (.preparing(progress: "Opening cmux…"), .full, true),
        (.unavailable(reason: "claude is not installed"), .full, true),
        (.sessionExists(label: "Resume in Claude", shortLabel: "Resume"), .full, false)
    ])
    func toolNameShowsOnlyInTheFullFormWithoutASession(state: AILaunchState, form: AILaunchButtonForm, expected: Bool) {
        #expect(state.showsToolName(form: form) == expected)
    }

    @Test(arguments: [
        (AILaunchState.ready, "Opens Claude Code"),
        (.sessionExists(label: "Resume in Claude", shortLabel: "Resume"), "Opens Claude Code"),
        (.preparing(progress: "Opening cmux…"), "Opening cmux…"),
        (.unavailable(reason: "claude is not installed"), "claude is not installed")
    ])
    func hintSaysTheProgressOrTheReasonWhenThereIsNoClick(state: AILaunchState, expected: String) {
        #expect(state.hint("Opens Claude Code") == expected)
    }

    @Test func flagsNameEachState() {
        #expect(AILaunchState.preparing(progress: "Opening cmux…").isPreparing)
        #expect(AILaunchState.sessionExists(label: "Resume in Claude", shortLabel: "Resume").hasSession)
        #expect(AILaunchState.unavailable(reason: "claude is not installed").isUnavailable)
        #expect(AILaunchState.ready.isPreparing == false)
        #expect(AILaunchState.ready.hasSession == false)
        #expect(AILaunchState.ready.isUnavailable == false)
    }
}
