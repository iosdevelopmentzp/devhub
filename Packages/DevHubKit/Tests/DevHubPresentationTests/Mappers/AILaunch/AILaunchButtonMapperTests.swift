import Foundation
import Testing
import DevHubDomain
import DevHubUI
@testable import DevHubPresentation

@Suite struct AILaunchButtonMapperTests {
    private let settings = AILaunchSettingsPolicy.settings(for: .buildErrors, layers: [], defaults: AILaunchDefaults())
    private let home = AILaunchRunsIn(name: "dev", icon: "house", sentence: "⌂ dev", createsWorktree: false)
    private let newWorktree = AILaunchRunsIn(name: "feature/x", icon: "plus.square.on.square", sentence: "a new worktree for feature/x", createsWorktree: true)

    private func record(key: String) -> AILaunchRecord {
        AILaunchRecord(id: "r", projectPath: ProjectSample.path, touchpoint: .buildErrors, problemKey: key, tool: .claude, checkoutPath: ProjectSample.path, sessionID: "s", sessionName: "Fix build · dev", startedAt: Date(timeIntervalSince1970: 0), folder: "/s/r")
    }

    private func make(step: AILaunchStep? = nil, current: AILaunchRecord? = nil, earlier: AILaunchRecord? = nil, runsIn: AILaunchRunsIn? = nil, settings: AILaunchSettings? = nil, request: AILaunchRequest = AILaunchSample.build()) -> AILaunchButtonModel? {
        AILaunchButtonMapper.model(request: request, settings: settings ?? self.settings, step: step, current: current, earlier: earlier, terminal: "cmux", runsIn: runsIn ?? home, checksFirst: false)
    }

    @Test func aReadyButtonNamesTheActionTheToolAndWhatItSends() throws {
        let model = try #require(make())

        #expect(model.label == "Fix 1 error")
        #expect(model.shortLabel == "Fix")
        #expect(model.toolName == "Claude")
        #expect(model.state == .ready)
        #expect(model.hint.hasPrefix("Opens Claude Code in cmux, in ⌂ dev. Sends 1 error, 1 warning and the build log ("))
        #expect(model.hint.hasSuffix("⌥-click to check or change it first."))
        #expect(model.menu == [.launch(.claude, title: "Fix with Claude Code"), .launch(.copilot, title: "Fix with Copilot CLI"), .checkFirst, .copyPrompt, .customize])
    }

    @Test(arguments: [
        (AILaunchStep.checkout, false, "Preparing the session…"),
        (.checkout, true, "Creating the worktree…"),
        (.writing, false, "Preparing the session…"),
        (.opening, false, "Opening cmux…"),
    ])
    func preparingShowsTheStep(step: AILaunchStep, createsWorktree: Bool, progress: String) {
        #expect(make(step: step, runsIn: createsWorktree ? newWorktree : home)?.state == .preparing(progress: progress))
    }

    @Test func aSessionOfTheSameProblemResumes() throws {
        let model = try #require(make(current: record(key: "build-1")))

        #expect(model.state == .sessionExists(label: "Resume in Claude", shortLabel: "Resume"))
        #expect(model.resumes == record(key: "build-1"))
        #expect(model.menu.contains(.startNewSession))
        #expect(model.hint.isEmpty == false)
    }

    @Test func anEarlierSessionIsOfferedInTheMenu() throws {
        let model = try #require(make(earlier: record(key: "old")))

        #expect(model.state == .ready)
        #expect(model.menu.contains(.resumeEarlier(record(key: "old"))))
    }

    @Test func aNewWorktreeIsNamedBeforeTheClick() throws {
        #expect(try #require(make(runsIn: newWorktree)).hint.hasPrefix("Creates a worktree for feature/x, then opens Claude Code in cmux there."))
    }

    @Test func aDisabledTouchpointHasNoButton() {
        var disabled = settings
        disabled.isEnabled = false

        #expect(make(settings: disabled) == nil)
    }

    @Test func aLabelOfTheConfigReplacesTheVerb() throws {
        var custom = settings
        custom.label = "Repair"

        let model = try #require(make(settings: custom))

        #expect(model.label == "Repair")
        #expect(model.menu.first == .launch(.claude, title: "Repair with Claude Code"))
    }

    @Test func aNewSessionIsNamedByTheToolAndHasNoPromptItems() throws {
        let session = AILaunchSettingsPolicy.settings(for: .session, layers: [], defaults: AILaunchDefaults())

        let model = try #require(make(current: record(key: "session"), settings: session, request: AILaunchSample.session))

        #expect(model.label == "Claude Code")
        #expect(model.state == .ready)
        #expect(model.menu == [.launch(.claude, title: "Start Claude Code"), .launch(.copilot, title: "Start Copilot CLI")])
        #expect(model.hint == "Opens Claude Code in cmux, in ⌂ dev.")
    }

    @Test func thePreviewModelIsReady() {
        #expect(AILaunchButtonModel.preview.state == .ready)
    }
}
