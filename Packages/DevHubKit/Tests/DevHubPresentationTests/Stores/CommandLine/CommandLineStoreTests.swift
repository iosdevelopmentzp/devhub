import DevHubDomain
import DevHubMocks
import DevHubTestSupport
import Foundation
import Testing
@testable import DevHubPresentation

@Suite struct CommandLineStoreTests {
    private let harness = StoreHarness()

    private var store: CommandLineStore {
        harness.commandLine
    }

    // MARK: Run

    @Test func runStartsZshRequestInTheProjectFolderWithTheScriptVariables() async throws {
        store.draft = "git log -3"

        store.submit()

        try await waitUntil { store.current?.status == .exited(0) }
        let request = try #require(harness.spies.commandLine.calls.first)
        #expect(request.command == "git log -3")
        #expect(request.folder == ProjectPath(ProjectSample.app.path).expanded)
        #expect(request.environment["DEVHUB_CHECKOUT_PATH"] == request.folder)
        #expect(request.environment["DEVHUB_VERSION"] == "1.0")
        #expect(request.environment["GIT_PAGER"] == "cat")
        #expect(request.environment["TERM"] == "dumb")
        #expect(store.draft.isEmpty)
    }

    @Test func runShowsTheOutputChunksAndTheExitCode() async throws {
        harness.spies.commandLine.events = [.output(["one", "two"]), .output(["three"]), .exited(2)]

        store.run("ls")

        try await waitUntil { store.current?.status == .exited(2) }
        #expect(store.lines == ["one", "two", "three"])
        #expect(store.receivedLineCount == 3)
        #expect(store.current?.finishedAt == Date(timeIntervalSince1970: 1_800_000_000))
    }

    @Test func runKeepsOnlyTheLastLines() async throws {
        let many = (1...(CommandLinePolicy.lineLimit + 10)).map(String.init)
        harness.spies.commandLine.events = [.output(many), .exited(0)]

        store.run("seq 5010")

        try await waitUntil { store.current?.status == .exited(0) }
        #expect(store.lines.count == CommandLinePolicy.lineLimit)
        #expect(store.lines.first == "11")
        #expect(store.receivedLineCount == CommandLinePolicy.lineLimit + 10)
    }

    @Test func blankCommandRunsNothing() async {
        store.run("   ")

        await harness.settle()
        #expect(harness.spies.commandLine.calls.isEmpty)
        #expect(store.current == nil)
    }

    @Test func secondRunWhileRunningPutsTheCommandIntoTheField() async throws {
        harness.spies.commandLine.holdsOpen = true
        store.run("sleep 10")
        try await waitUntil { harness.spies.commandLine.calls.count == 1 }

        store.run("git status")

        #expect(harness.spies.commandLine.calls.count == 1)
        #expect(store.draft == "git status")
        store.stop()
        try await waitUntil { store.isRunning == false }
    }

    @Test func aFailureToStartIsLogged() async throws {
        harness.spies.commandLine.events = []
        harness.spies.commandLine.runError = TestError.scripted("zsh not found")

        store.run("git status")

        try await waitUntil { store.current?.status == .failed(TestError.scripted("zsh not found").localizedDescription) }
        #expect(harness.lastActivity?.title == "Could not run git")
        #expect(harness.lastActivity?.outcome == .failure)
        #expect(harness.postedLabels.contains("branchesChanged") == false)
    }

    @Test func aNonZeroExitIsLoggedWithTheProgramOnly() async throws {
        harness.spies.commandLine.events = [.exited(1)]

        store.run("grep token=secret file.txt")

        try await waitUntil { store.current?.status == .exited(1) }
        #expect(harness.lastActivity?.title == "grep exited with code 1")
        #expect(harness.lastActivity?.detail.contains("secret") == false)
    }

    // MARK: Stop

    @Test func stopEndsTheRunAndTheStream() async throws {
        harness.spies.commandLine.holdsOpen = true
        harness.spies.commandLine.events = [.output(["started"])]
        store.run("sleep 30")
        try await waitUntil { store.lines == ["started"] }

        store.stop()

        try await waitUntil { store.current?.status == .stopped }
        #expect(harness.spies.commandLine.terminationCount == 1)
        #expect(store.isRunning == false)
    }

    // MARK: Events

    @Test func aGitCommandRefreshesGitAndWorktrees() async throws {
        store.run("git fetch && git rebase origin/main")

        try await waitUntil { harness.postedLabels.contains("branchesChanged") }
    }

    @Test func aStoppedGitCommandStillRefreshes() async throws {
        harness.spies.commandLine.holdsOpen = true
        store.run("git gc")
        try await waitUntil { harness.spies.commandLine.calls.count == 1 }

        store.stop()

        try await waitUntil { harness.postedLabels.contains("branchesChanged") }
    }

    @Test func anotherCommandPostsNothing() async throws {
        store.run("ls -la")

        try await waitUntil { store.current?.status == .exited(0) }
        #expect(harness.postedLabels.isEmpty)
    }

    // MARK: History

    @Test func runAddsTheCommandToTheSavedHistory() async throws {
        store.run("git log")
        try await waitUntil { store.isRunning == false }
        store.run("git status")
        try await waitUntil { store.isRunning == false }

        #expect(store.history == ["git log", "git status"])
        #expect(harness.store.decode([String].self, forKey: "commandLine.history") == ["git log", "git status"])
    }

    @Test func historyIsReadFromTheStore() {
        let saved = InMemoryKeyValueStore()
        saved.encode(["git reflog"], forKey: "commandLine.history")

        let harness = StoreHarness(store: saved)

        #expect(harness.commandLine.history == ["git reflog"])
    }

    @Test func upShowsOlderCommandsAndDownComesBackToTheDraft() {
        let saved = InMemoryKeyValueStore()
        saved.encode(["git log", "git status"], forKey: "commandLine.history")
        let store = StoreHarness(store: saved).commandLine
        store.draft = "git br"

        store.showOlderCommand()
        #expect(store.draft == "git status")
        store.showOlderCommand()
        #expect(store.draft == "git log")
        store.showOlderCommand()
        #expect(store.draft == "git log")
        store.showNewerCommand()
        #expect(store.draft == "git status")
        store.showNewerCommand()
        #expect(store.draft == "git br")
    }

    @Test func downWithoutHistoryNavigationKeepsTheDraft() {
        store.draft = "git"

        store.showNewerCommand()

        #expect(store.draft == "git")
    }

    // MARK: Clear and focus

    @Test func clearRemovesTheLastRun() async throws {
        harness.spies.commandLine.events = [.output(["one"]), .exited(0)]
        store.run("echo one")
        try await waitUntil { store.isRunning == false }

        store.clear()

        #expect(store.current == nil)
        #expect(store.lines.isEmpty)
    }

    @Test func requestFocusChangesTheFocusRequest() {
        let before = store.focusRequest

        store.requestFocus()

        #expect(store.focusRequest == before + 1)
    }
}
