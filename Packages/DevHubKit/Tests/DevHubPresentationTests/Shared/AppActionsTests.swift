import DevHubDomain
import DevHubMocks
import DevHubTestSupport
import Foundation
import Testing
@testable import DevHubPresentation

@Suite struct AppActionsTests {
    @Test func showPullRequestOpensTheGitLabTabAndRevealsIt() async throws {
        let assembly = PresentationAssembly.preview()

        assembly.appActions.showPullRequest(iid: 1839)

        #expect(assembly.navigator.selection == .feature(.pullRequests))
        try await waitUntil { assembly.pullRequests.expandedID == 1839 }
        #expect(assembly.pullRequests.revealedID == 1839)
    }

    @Test func runInCommandLineShowsTheCommandLineAndRunsTheCommand() async throws {
        let (ports, spies) = Ports.spies()
        let assembly = spyAssembly(ports)

        assembly.appActions.runInCommandLine("git reflog")

        #expect(assembly.output.isVisible)
        #expect(assembly.output.mode == .commandLine)
        try await waitUntil { spies.commandLine.calls.map(\.command) == ["git reflog"] }
    }

    @Test func showCommandLineAsksForTheFocus() {
        let assembly = PresentationAssembly.preview()
        let before = assembly.commandLine.focusRequest

        assembly.appActions.showCommandLine()

        #expect(assembly.output.mode == .commandLine)
        #expect(assembly.commandLine.focusRequest == before + 1)
    }

    @Test func makeActiveChangesTheContextAndKeepsTheTab() {
        let assembly = PresentationAssembly.preview()
        let tab = assembly.navigator.selection

        assembly.appActions.makeActive(path: "/tmp/worktree")

        #expect(assembly.navigator.selection == tab)
        #expect(assembly.workContext.checkoutPath == "/tmp/worktree")
    }

    @Test func switchRunsInTheActiveCheckout() async throws {
        let (ports, spies) = Ports.spies()
        let assembly = spyAssembly(ports)
        spies.worktrees.listResult = .success([WorktreeSample.main, WorktreeSample.feature])
        await assembly.worktrees.refresh()
        assembly.workContext.makeActive(WorktreeSample.feature.path)

        assembly.appActions.switchToBranch("feature/other")

        try await waitUntil {
            spies.git.calls.contains { call in
                guard case .perform(_, let path) = call else { return false }
                return path == WorktreeSample.feature.path
            }
        }
        #expect(spies.git.calls.contains { call in
            guard case .perform(_, let path) = call else { return false }
            return path == ProjectSample.path
        } == false)
    }

    @Test func switchWithLocalChangesOpensTheGitTab() async {
        let (ports, spies) = Ports.spies()
        let assembly = spyAssembly(ports)
        var dirty = WorktreeSample.main
        dirty.changedFiles = 2
        spies.worktrees.listResult = .success([dirty])
        await assembly.worktrees.refresh()

        assembly.appActions.switchToBranch("feature/other")

        #expect(assembly.navigator.selection == .feature(.git))
        #expect(spies.git.calls.contains { if case .perform = $0 { true } else { false } } == false)
    }

    @Test func aBranchStepOpensItsPlace() {
        let assembly = PresentationAssembly.preview()

        assembly.appActions.openBranchStep("changes", of: .preview)
        #expect(assembly.navigator.selection == .feature(.git))
        #expect(assembly.git.section == .changes)

        assembly.appActions.openBranchStep("checks", of: .preview)
        #expect(assembly.navigator.selection == .feature(.pullRequests))
    }

    @Test func fixThreadsLaunchesInTheWorktreeThroughASessionFolder() async throws {
        let (ports, spies) = Ports.spies()
        let assembly = spyAssembly(ports)
        let thread = ReviewThread(id: "t1", noteID: 1, author: "lee", body: "Rename", filePath: "a.swift", line: 3, isOnOldLine: false, replies: [])
        spies.git.webURLResult = URL(string: "https://gitlab.example.com/team/app")
        spies.codeHost.detailsResult = .success(PullRequestDetails(description: "", threads: [thread]))
        spies.worktrees.listResult = .success([WorktreeSample.main, WorktreeSample.feature])
        await assembly.worktrees.refresh()

        assembly.appActions.fixThreads(with: .claude, PullRequestSummaryFixture.open)

        try await waitUntil { spies.opener.calls.count == 1 }
        guard case let .runInTerminal(app, path, command) = spies.opener.calls[0] else {
            Issue.record("Expected a terminal run")
            return
        }
        #expect(app == AppSettings().terminal)
        #expect(path == WorktreeSample.feature.path)
        #expect(command.hasPrefix("claude --add-dir '/sessions/"))
        #expect(command.hasSuffix("/prompt.md')\""))
        #expect(spies.aiSessionFolders.writtenTexts["prompt.md"]?.contains("> Rename") == true)
        #expect(spies.reviewPrompts.calls.isEmpty)
        try await waitUntil { assembly.aiLaunch.steps.isEmpty }

        assembly.appActions.fixThreads(with: .copilot, PullRequestSummaryFixture.open)

        try await waitUntil { spies.opener.calls.count == 2 }
        guard case let .runInTerminal(_, _, copilot) = spies.opener.calls[1] else { return }
        #expect(copilot.hasPrefix("copilot --add-dir '/sessions/"))
        #expect(copilot.contains(" -i \"$(cat '/sessions/"))
        #expect(spies.worktrees.calls.contains { if case .create = $0 { true } else { false } } == false)
    }

    @Test func fixThreadsWithoutThreadsStartsNothing() async throws {
        let (ports, spies) = Ports.spies()
        let assembly = spyAssembly(ports)
        spies.git.webURLResult = URL(string: "https://gitlab.example.com/team/app")

        assembly.appActions.fixThreads(with: .claude, PullRequestSummaryFixture.open)

        try await waitUntil { assembly.activity.events.first?.title == "!21 has no open threads" }
        #expect(spies.opener.calls.isEmpty)
    }

    @Test func fixBuildWithoutErrorsStartsNothing() async throws {
        let (ports, spies) = Ports.spies()
        let assembly = spyAssembly(ports)

        assembly.appActions.fixBuild(with: .copilot)

        try await waitUntil { assembly.activity.events.first?.title == "Nothing to fix" }
        #expect(spies.opener.calls.isEmpty)
        #expect(spies.reviewPrompts.calls.isEmpty)
    }

    @Test func fixTestsWithoutARunStartsNothing() async {
        let (ports, spies) = Ports.spies()
        let assembly = spyAssembly(ports)

        assembly.appActions.fixTests(with: .claude, worktreeID: "/tmp/none")
        await Task.yield()

        #expect(spies.opener.calls.isEmpty)
        #expect(spies.reviewPrompts.calls.isEmpty)
    }

    @Test func startAISessionRunsTheToolWithoutAPromptInTheFolder() async throws {
        let (ports, spies) = Ports.spies()
        let assembly = spyAssembly(ports)

        assembly.appActions.startAISession(.copilot, at: "/tmp/DevHubTests/wt")

        try await waitUntil { spies.opener.calls.count == 1 }
        guard case let .runInTerminal(app, path, command) = spies.opener.calls[0] else { return }
        #expect(app == AppSettings().terminal)
        #expect(path == "/tmp/DevHubTests/wt")
        #expect(command.hasPrefix("copilot --add-dir '/sessions/"))
        #expect(command.contains("prompt.md") == false)
        try await waitUntil { assembly.activity.events.first?.title == "Started Copilot CLI: New session" }
    }

    @Test func toggleWatchFlipsTheWatchAndShowsAToast() {
        let assembly = PresentationAssembly.preview()

        assembly.appActions.toggleWatch(iid: 12)

        #expect(assembly.openPullRequests.watchedIDs == [12])
        #expect(assembly.toaster.text?.hasPrefix("Watching ") == true)

        assembly.appActions.toggleWatch(iid: 12)

        #expect(assembly.openPullRequests.watchedIDs.isEmpty)
        #expect(assembly.toaster.text?.hasPrefix("Stopped watching ") == true)
    }

    @Test func unsubscribingARequestShowsAToast() async throws {
        let assembly = PresentationAssembly.preview()
        await assembly.pullRequests.refresh()
        let request = try #require(assembly.pullRequests.requests.first)

        assembly.appActions.setSubscribed(false, iid: request.iid)

        try await waitUntil { assembly.toaster.text?.hasPrefix("Unsubscribed from ") == true }
        #expect(assembly.pullRequestSubscriptions.changes == [request.iid: false])
    }

    @Test func openingTheInboxTargetShowsTheInboxPane() {
        let assembly = PresentationAssembly.preview()

        assembly.appActions.open(ActivityTarget.inbox)

        #expect(assembly.navigator.selection == .feature(.notifications))
        #expect(assembly.inbox.pane == .inbox)
    }

    private func spyAssembly(_ ports: Ports) -> PresentationAssembly {
        PresentationAssembly(
            ports: ports,
            useCases: UseCases(ports: ports),
            store: InMemoryKeyValueStore(),
            commandLog: CommandLog(),
            projects: [ProjectSample.app],
            selectedProjectID: nil,
            settings: AppSettings(),
            recentEvents: []
        )
    }

    @Test func activityTargetsOpenTheirPlace() async throws {
        let assembly = PresentationAssembly.preview()

        assembly.appActions.open(ActivityTarget.reviewQueue)
        #expect(assembly.navigator.selection == .feature(.pullRequests))
        #expect(assembly.pullRequests.scope == .reviewing)

        assembly.appActions.open(ActivityTarget.worktree(path: "/w"))
        #expect(assembly.navigator.selection == .feature(.worktrees))

        assembly.appActions.open(ActivityTarget.build)
        #expect(assembly.navigator.selection == .feature(.simulators))

        assembly.appActions.open(ActivityTarget.aiSessions)
        #expect(assembly.navigator.selection == .feature(.ai))

        assembly.appActions.open(ActivityTarget.pullRequest(iid: 1839))
        #expect(assembly.navigator.selection == .feature(.pullRequests))
        try await waitUntil { assembly.pullRequests.revealedID == 1839 }
    }

    @Test func openNotificationsShowsTheScreen() {
        let assembly = PresentationAssembly.preview()

        assembly.appActions.openNotifications()

        #expect(assembly.navigator.selection == .feature(.notifications))
    }

    @Test func todayTargetsOpenTheirPlace() {
        let assembly = PresentationAssembly.preview()

        assembly.appActions.open(.pullRequests(.reviewing))
        #expect(assembly.navigator.selection == .feature(.pullRequests))
        #expect(assembly.pullRequests.scope == .reviewing)

        assembly.appActions.open(.worktrees)
        #expect(assembly.navigator.selection == .feature(.worktrees))

        assembly.appActions.open(.simulators)
        #expect(assembly.navigator.selection == .feature(.simulators))

        assembly.appActions.open(TodayTarget.git)
        #expect(assembly.navigator.selection == .feature(.git))

        assembly.appActions.open(.worktrees)
        assembly.appActions.open(ActivityTarget.git)
        #expect(assembly.navigator.selection == .feature(.git))
    }
}
