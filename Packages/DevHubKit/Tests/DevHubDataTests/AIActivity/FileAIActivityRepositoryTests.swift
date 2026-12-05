import DevHubDomain
import DevHubTestSupport
import Foundation
import Testing
@testable import DevHubData

@Suite struct FileAIActivityRepositoryTests {
    private typealias Lines = AIActivityLineFixture

    private let directory: TemporaryDirectory
    private let repository: FileAIActivityRepository
    private let now = ISO8601.date(from: "2026-12-05T08:00:30Z")!
    private static let sessionID = "3f6c2a1e-8b4d-4c7a-9e2f-1a5b7c9d0e21"

    init() throws {
        directory = try TemporaryDirectory()
        repository = FileAIActivityRepository(
            claudeSessions: directory.url.appendingPathComponent("sessions"),
            claudeProjects: directory.url.appendingPathComponent("projects"),
            copilotSessions: directory.url.appendingPathComponent("session-state"),
            screen: SpyScreenStateRepository(),
            processes: FakeProcessProbe(running: [4242]),
            pause: { _, _ in },
            timeZone: TimeZone(identifier: "UTC")!
        )
    }

    // MARK: Claude Code

    @Test func aLiveClaudeSessionIsListedWithItsState() async throws {
        try session(status: "busy", waitingFor: nil, pid: 4242)
        try transcript([Lines.claudePrompt, Lines.claudeToolCall])

        let list = await repository.snapshot(full: true, now: now)

        let activity = try #require(list.first)
        #expect(list.count == 1)
        #expect(activity.id == Self.sessionID)
        #expect(activity.name == "ABC-123 short title")
        #expect(activity.provider == .claude)
        #expect(activity.folder == "/Users/alex/Projects/example-app")
        #expect(activity.state == .working)
        #expect(activity.processID == 4242)
        #expect(activity.turnStartedAt == ISO8601.date(from: "2026-12-05T08:00:00Z"))
    }

    @Test func aSessionWhoseProcessIsGoneIsLeftOut() async throws {
        try session(status: "busy", waitingFor: nil, pid: 5151)

        #expect(await repository.snapshot(full: true, now: now).isEmpty)
    }

    @Test func aOneShotRunIsLeftOut() async throws {
        _ = try directory.write(#"{"pid":4242,"sessionId":"a1","cwd":"/Users/alex","entrypoint":"sdk-cli","status":"busy"}"#, to: "sessions/4242.json")

        #expect(await repository.snapshot(full: true, now: now).isEmpty)
    }

    @Test func aWaitingStatusNeedsPermission() async throws {
        try session(status: "waiting", waitingFor: "permission prompt", pid: 4242)

        let list = await repository.snapshot(full: true, now: now)

        #expect(list.map(\.state) == [.needsPermission])
    }

    @Test func newLinesOfTheTranscriptChangeTheState() async throws {
        try session(status: "busy", waitingFor: nil, pid: 4242)
        let file = try transcript([Lines.claudePrompt, Lines.claudeToolCall])
        _ = await repository.snapshot(full: true, now: now)

        try session(status: "idle", waitingFor: nil, pid: 4242)
        try append([Lines.claudeToolResult, Lines.claudeReply, Lines.claudeTurnDuration], to: file)
        let list = await repository.snapshot(full: false, now: ISO8601.date(from: "2026-12-05T08:01:20Z")!)

        let activity = try #require(list.first)
        #expect(activity.state == .finished)
        #expect(activity.turnDuration == 75)
    }

    @Test func aTranscriptWithoutStatusGivesAGuessAfterSilence() async throws {
        _ = try directory.write(Lines.sessionFileWithoutStatus, to: "sessions/4242.json")
        try transcript([Lines.claudePrompt, Lines.claudeToolCall])

        let list = await repository.snapshot(full: true, now: ISO8601.date(from: "2026-12-05T08:00:20Z")!)

        #expect(list.map(\.state) == [.needsPermission])
        #expect(list.map(\.isGuess) == [true])
    }

    @Test func aNewSessionShowsAfterTheNextScanOfTheFolder() async throws {
        try session(status: "idle", waitingFor: nil, pid: 4242)
        _ = await repository.snapshot(full: true, now: now)
        _ = try directory.write(#"{"pid":4242,"sessionId":"b2","cwd":"/Users/alex/Projects/example-app","status":"busy"}"#, to: "sessions/4243.json")

        let hot = await repository.snapshot(full: false, now: now.addingTimeInterval(2))
        let scanned = await repository.snapshot(full: false, now: now.addingTimeInterval(15))

        #expect(hot.count == 1)
        #expect(scanned.count == 2)
    }

    @Test func anotherSessionInTheSameProcessStartsAFreshTurn() async throws {
        try session(status: "busy", waitingFor: nil, pid: 4242)
        try transcript([Lines.claudePrompt, Lines.claudeToolCall])
        _ = await repository.snapshot(full: true, now: now)

        _ = try directory.write(#"{"pid":4242,"sessionId":"c3","cwd":"/Users/alex/Projects/example-app","status":"idle"}"#, to: "sessions/4242.json")
        let list = await repository.snapshot(full: false, now: now)

        #expect(list.map(\.id) == ["c3"])
        #expect(list.map(\.state) == [.idle])
        #expect(list.first?.turnStartedAt == nil)
    }

    @Test func aTranscriptInAnotherFolderIsFound() async throws {
        try session(status: "idle", waitingFor: nil, pid: 4242)
        _ = try directory.write([Lines.claudePrompt, Lines.claudeTurnDuration].joined(separator: "\n") + "\n", to: "projects/-Users-alex/\(Self.sessionID).jsonl")

        let list = await repository.snapshot(full: true, now: now.addingTimeInterval(60))

        #expect(list.map(\.state) == [.finished])
    }

    // MARK: Copilot CLI

    @Test func aRecentCopilotSessionIsListed() async throws {
        try copilot(id: "7a1d9e44", lines: [Lines.copilotPrompt, Lines.copilotToolStart, Lines.copilotPermission])

        let list = await repository.snapshot(full: true, now: now)

        let activity = try #require(list.first)
        #expect(activity.id == "7a1d9e44")
        #expect(activity.provider == .copilot)
        #expect(activity.name == "Split the run bar")
        #expect(activity.folder == "/Users/alex/Projects/example-app")
        #expect(activity.state == .needsPermission)
        #expect(activity.processID == nil)
    }

    @Test func aCopilotSessionThatShutDownIsLeftOut() async throws {
        try copilot(id: "7a1d9e44", lines: [Lines.copilotPrompt, Lines.copilotReply, Lines.copilotLastStepEnd, Lines.copilotShutdown])

        #expect(await repository.snapshot(full: true, now: now).isEmpty)
    }

    @Test func aCopilotSessionOlderThanAnHourIsLeftOut() async throws {
        let events = try copilot(id: "7a1d9e44", lines: [Lines.copilotPrompt])
        try FileManager.default.setAttributes([.modificationDate: now.addingTimeInterval(-3_700)], ofItemAtPath: events.path)

        #expect(await repository.snapshot(full: true, now: now).isEmpty)
    }

    @Test func aCopilotSessionWithoutAFolderIsLeftOut() async throws {
        _ = try directory.write(Lines.copilotPrompt + "\n", to: "session-state/9b1f0e7a/events.jsonl")
        _ = try directory.write("summary: no folder\n", to: "session-state/9b1f0e7a/workspace.yaml")

        #expect(await repository.snapshot(full: true, now: now).isEmpty)
    }

    // MARK: Files

    @Test func missingRootsGiveAnEmptyList() async {
        #expect(await repository.snapshot(full: true, now: now).isEmpty)
        #expect(await repository.lastFileChange() == nil)
    }

    @Test func theLastFileChangeIsTheNewestWatchedFile() async throws {
        try session(status: "busy", waitingFor: nil, pid: 4242)
        let file = try transcript([Lines.claudePrompt])
        let newest = Date(timeIntervalSince1970: 1_800_000_000)
        try FileManager.default.setAttributes([.modificationDate: newest], ofItemAtPath: file.path)
        try FileManager.default.setAttributes([.modificationDate: newest.addingTimeInterval(-60)], ofItemAtPath: directory.path("sessions/4242.json"))

        _ = await repository.snapshot(full: true, now: now)

        #expect(await repository.lastFileChange() == newest)
    }

    // MARK: Helpers

    private func session(status: String, waitingFor: String?, pid: Int32) throws {
        let wait = waitingFor.map { #","waitingFor":"\#($0)""# } ?? ""
        let text = #"{"pid":\#(pid),"sessionId":"\#(Self.sessionID)","cwd":"/Users/alex/Projects/example-app","kind":"interactive","entrypoint":"cli","name":"ABC-123 short title","status":"\#(status)"\#(wait),"statusUpdatedAt":1796461275000,"updatedAt":1796461275000}"#
        _ = try directory.write(text, to: "sessions/\(pid).json")
    }

    @discardableResult
    private func transcript(_ lines: [String]) throws -> URL {
        try directory.write(lines.joined(separator: "\n") + "\n", to: "projects/-Users-alex-Projects-example-app/\(Self.sessionID).jsonl")
    }

    private func append(_ lines: [String], to file: URL) throws {
        let handle = try FileHandle(forWritingTo: file)
        try handle.seekToEnd()
        try handle.write(contentsOf: Data((lines.joined(separator: "\n") + "\n").utf8))
        try handle.close()
    }

    @discardableResult
    private func copilot(id: String, lines: [String]) throws -> URL {
        _ = try directory.write("cwd: /Users/alex/Projects/example-app\nsummary: Split the run bar\n", to: "session-state/\(id)/workspace.yaml")
        return try directory.write(lines.joined(separator: "\n") + "\n", to: "session-state/\(id)/events.jsonl")
    }
}

private struct FakeProcessProbe: AIActivityProcessProbing {
    let running: Set<Int32>

    func isRunning(_ processID: Int32, startedAt expected: Date?) -> Bool {
        running.contains(processID)
    }
}
