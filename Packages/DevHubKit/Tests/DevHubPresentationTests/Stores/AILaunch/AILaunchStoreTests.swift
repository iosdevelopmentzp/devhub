import Foundation
import Testing
import DevHubDomain
import DevHubMocks
import DevHubTestSupport
import DevHubUI
@testable import DevHubPresentation

@Suite struct AILaunchStoreTests {
    private let harness = StoreHarness()
    private let sessionID = "11111111-2222-3333-4444-555555555555"

    private var store: AILaunchStore {
        harness.aiLaunch
    }

    private func finish() async throws {
        try await waitUntil { store.steps.isEmpty }
    }

    private func command() throws -> String {
        guard case let .runInTerminal(_, _, command) = try #require(harness.spies.opener.calls.first) else { return "" }
        return command
    }

    @Test func aClickSetsPreparingBeforeAnyFileOrShellCall() async throws {
        let request = AILaunchSample.build()

        store.launch(request)

        #expect(store.step(for: request) == .checkout)
        #expect(store.buttonModel(for: request)?.state == .preparing(progress: "Preparing the session…"))
        #expect(harness.spies.aiSessionFolders.calls.isEmpty)
        #expect(harness.spies.opener.calls.isEmpty)
        try await finish()
        #expect(harness.spies.aiSessionFolders.calls.isEmpty == false)
        #expect(harness.spies.aiSessionFolders.mainThreadCalls == 0)
        #expect(harness.spies.opener.mainThreadCalls == 0)
    }

    @Test func aSecondClickWhilePreparingStartsNothing() async throws {
        let request = AILaunchSample.build()

        store.launch(request)
        store.launch(request)
        try await finish()

        #expect(harness.spies.opener.calls.count == 1)
    }

    @Test func aLaunchSavesARecordAndWritesTheActivityLine() async throws {
        let request = AILaunchSample.build()

        store.launch(request)
        try await finish()

        let record = try #require(store.records.first)
        #expect(record.sessionID == sessionID)
        #expect(record.checkoutPath == ProjectSample.path)
        #expect(record.sessionName == "Fix build · dev")
        #expect(harness.store.data(forKey: "ai.launch.records") != nil)
        #expect(harness.lastActivity?.title == "Started Claude Code: Fix 1 build error")
        #expect(harness.lastActivity?.detail.contains("Terminal · 1 attachment") == true)
        #expect(try command().hasPrefix("claude --add-dir '/sessions/App/"))
    }

    @Test func sessionExistsEndsWhenTheProblemChanges() async throws {
        store.launch(AILaunchSample.build(problemKey: "one"))
        try await finish()

        let same = try #require(store.buttonModel(for: AILaunchSample.build(problemKey: "one")))
        let changed = try #require(store.buttonModel(for: AILaunchSample.build(problemKey: "two")))

        #expect(same.state == .sessionExists(label: "Resume in Claude", shortLabel: "Resume"))
        #expect(same.resumes?.sessionID == sessionID)
        #expect(same.menu.contains(.startNewSession))
        #expect(changed.state == .ready)
        #expect(changed.menu.contains { if case .resumeEarlier = $0 { true } else { false } })
    }

    @Test func resumeRunsTheResumeCommandInTheCheckout() async throws {
        store.launch(AILaunchSample.build())
        try await finish()
        let record = try #require(store.records.first)

        store.resume(record)

        try await waitUntil { harness.spies.opener.calls.count == 2 }
        #expect(harness.spies.opener.calls.last == .runInTerminal(AppSettings().terminal, path: ProjectSample.path, command: "claude --resume '\(sessionID)'"))
    }

    @Test func aFailedTerminalIsLoggedAndTheButtonIsReadyAgain() async throws {
        harness.spies.opener.runInTerminalResult = "Unable to find application named 'cmux'"
        let request = AILaunchSample.build()

        store.launch(request)
        try await finish()

        #expect(harness.lastActivity?.title == "Could not open Terminal")
        #expect(harness.lastActivity?.outcome == .failure)
        #expect(store.records.isEmpty)
        #expect(store.buttonModel(for: request)?.state == .ready)
    }

    @Test func aRequestOfABranchRunsInItsWorktree() async throws {
        harness.spies.worktrees.listResult = .success([WorktreeSample.main, WorktreeSample.feature])
        await harness.worktrees.refresh()

        store.launch(AILaunchSample.build(checkout: .branch("feature/login")))
        try await finish()

        guard case let .runInTerminal(_, path, _) = try #require(harness.spies.opener.calls.first) else { return }
        #expect(path == WorktreeSample.feature.path)
        #expect(harness.operations.records.isEmpty)
    }

    @Test func aMissingWorktreeMakesTheLaunchAnOperation() async throws {
        harness.spies.worktrees.listResult = .success([WorktreeSample.main])
        await harness.worktrees.refresh()
        let request = AILaunchSample.build(checkout: .branch("feature/new-one"))

        #expect(store.runsIn(for: request.checkout).createsWorktree)
        store.launch(request)

        #expect(harness.operations.records.first?.title == "Fix 1 build error with Claude Code")
        try await finish()
    }

    @Test func theChoiceOfTheCardChangesToolPromptAndAttachments() async throws {
        store.launch(AILaunchSample.build(), choice: AILaunchChoice(tool: .copilot, instruction: "Only explain the errors.", attachmentIDs: []))
        try await finish()

        #expect(try command().hasPrefix("copilot --add-dir '/sessions/App/"))
        #expect(harness.spies.aiSessionFolders.writtenTexts["prompt.md"]?.contains("## What to do\n\nOnly explain the errors.") == true)
        #expect(harness.spies.aiSessionFolders.calls.contains { if case .writeLines = $0 { true } else { false } } == false)
        #expect(store.records.first?.sessionID == nil)
    }

    @Test func aNewSessionHasNoPromptAndNoSessionExistsState() async throws {
        store.launch(AILaunchSample.session)
        try await finish()

        #expect(try command() == "claude --add-dir '/sessions/App/\(store.records.first.map { ($0.folder as NSString).lastPathComponent } ?? "")' --name 'Session · dev' --session-id '\(sessionID)'")
        #expect(store.buttonModel(for: AILaunchSample.session)?.state == .ready)
    }

    @Test func theConfigCanTurnATouchpointOffAndChangeTheTool() async {
        harness.spies.config.loadResult = ResolvedConfig(project: .empty, actions: [], tabs: [], issues: [], layers: [], aiLayers: [
            AILaunchLayerConfig(layer: .project, ai: AIConfig(launch: AILaunchConfig(tool: .copilot), prompts: ["crash": AILaunchPromptConfig(enabled: false)]), promptFiles: [:]),
        ])
        await harness.config.reload()

        #expect(store.buttonModel(for: AILaunchSample.build())?.toolName == "Copilot")
        #expect(store.buttonModel(for: AILaunchRequest(touchpoint: .crash, problemKey: "c", subject: "App", checkout: .path(ProjectSample.path))) == nil)
    }

    @Test func theSessionNameAndRunsInNameTheSameBranch() async {
        harness.spies.worktrees.listResult = .success([WorktreeSample.main, WorktreeSample.feature])
        await harness.worktrees.refresh()
        let main = AILaunchRequestMapper.build(scheme: "App", checkoutPath: WorktreeSample.main.path, branch: harness.worktrees.worktree(atPath: WorktreeSample.main.path)?.branch, issues: AILaunchSample.issues, log: [])
        let feature = AILaunchRequestMapper.build(scheme: "App", checkoutPath: WorktreeSample.feature.path, branch: harness.worktrees.worktree(atPath: WorktreeSample.feature.path)?.branch, issues: AILaunchSample.issues, log: [])

        let mainCard = store.cardModel(for: main, choice: AILaunchChoice())
        let featureCard = store.cardModel(for: feature, choice: AILaunchChoice())

        #expect(mainCard.runsIn.name == "dev")
        #expect(mainCard.sessionName == "Fix build · dev")
        #expect(featureCard.runsIn.name == "feature/login")
        #expect(featureCard.sessionName == "Fix build · feature/login")
    }

    @Test func useAsDefaultSavesTheToolForThePlainClick() {
        store.useAsDefault(.copilot)

        #expect(store.settings(for: .buildErrors).tool == .copilot)
        #expect(harness.store.data(forKey: "ai.launch.defaults") != nil)
    }

    @Test func checkFirstAndRemoteControlAreSaved() {
        store.setChecksFirst(true)
        store.setRemoteControl(true)

        #expect(store.buttonModel(for: AILaunchSample.build())?.checksFirst == true)
        #expect(store.settings(for: .buildErrors).remoteControl)
    }

    @Test func copyPromptCopiesTheTextWithoutWritingAFile() async throws {
        store.copyPrompt(AILaunchSample.build())

        try await waitUntil { harness.copied.isEmpty == false }
        #expect(harness.copied.first?.contains("# Build errors of App in ~/App") == true)
        #expect(harness.spies.aiSessionFolders.calls.isEmpty)
    }

    @Test func saveAsDefaultWritesThePromptFileIntoTheLayer() async throws {
        store.saveAsDefault("Fix it my way.", touchpoint: .buildErrors, layer: .global)

        try await waitUntil { harness.spies.config.calls.contains(.writePrompt("Fix it my way.", key: "buildErrors", layer: .global, projectPath: ProjectSample.path)) }
        try await waitUntil { harness.lastActivity?.title == "Saved the prompt of build errors" }
    }

    @Test func cleanOldSessionsKeepsTheFolderOfAFavouriteSession() async throws {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        harness.spies.aiSessionFolders.foldersResult = [
            AISessionFolder(path: "/sessions/App/old", createdAt: now.addingTimeInterval(-20 * 86_400), bytes: 10),
            AISessionFolder(path: "/sessions/App/new", createdAt: now.addingTimeInterval(-86_400), bytes: 10),
        ]

        await store.cleanOldSessions()

        #expect(harness.spies.aiSessionFolders.calls.last == .remove(["/sessions/App/old"]))
        #expect(harness.lastActivity?.title == "Removed 1 old AI session folder")
    }

    @Test func aRequestFromTheEventsLaunches() async throws {
        _ = store

        harness.events.requestAILaunch(AILaunchSample.build(), choice: AILaunchChoice())
        try await waitUntil { harness.spies.opener.calls.count == 1 }
        try await finish()
    }
}
