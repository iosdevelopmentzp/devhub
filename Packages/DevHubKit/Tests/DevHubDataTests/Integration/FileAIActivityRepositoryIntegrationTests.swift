import DevHubDomain
import DevHubTestSupport
import Darwin
import Foundation
import Testing
@testable import DevHubData

@Suite(.tags(.integration), .timeLimit(.minutes(1))) struct FileAIActivityRepositoryIntegrationTests {
    private typealias Lines = AIActivityLineFixture

    private let directory: TemporaryDirectory
    private let screen = SpyScreenStateRepository()
    private static let sessionID = "3f6c2a1e-8b4d-4c7a-9e2f-1a5b7c9d0e21"

    init() throws {
        directory = try TemporaryDirectory()
    }

    @Test func theProbeSeesThisProcessAndItsStart() throws {
        let probe = SystemAIActivityProcessProbe()
        let started = try #require(SystemAIActivityProcessProbe.startTime(of: getpid()))

        #expect(probe.isRunning(getpid(), startedAt: nil))
        #expect(probe.isRunning(getpid(), startedAt: started.addingTimeInterval(1)))
        #expect(probe.isRunning(getpid(), startedAt: started.addingTimeInterval(-3_600)) == false)
        #expect(probe.isRunning(Int32.max, startedAt: nil) == false)
        #expect(probe.isRunning(0, startedAt: nil) == false)
    }

    @Test func theStreamGivesTheListAndThenEachChange() async throws {
        let transcript = try writeSession()
        var iterator = repository().activities().makeAsyncIterator()

        let first = try #require(await iterator.next())
        try append([Lines.claudeToolResult, Lines.claudeReply, Lines.claudeTurnDuration], to: transcript)
        try writeSessionFile(status: "idle")
        var second: [AIActivity] = []
        while second.first?.turnDuration == nil || second.first?.state == .working {
            second = try #require(await iterator.next())
        }

        #expect(first.map(\.state) == [.working])
        #expect(first.map(\.processID) == [getpid()])
        #expect(second.map(\.turnDuration) == [75])
        #expect(second.map(\.state).allSatisfy { $0 == .finished || $0 == .idle })
    }

    @Test func aWakeAfterALockReadsAgain() async throws {
        let transcript = try writeSession()
        var iterator = repository().activities().makeAsyncIterator()
        _ = try #require(await iterator.next())

        screen.emit(.locked)
        try append([Lines.claudeToolResult, Lines.claudeReply, Lines.claudeTurnDuration], to: transcript)
        try writeSessionFile(status: "idle")
        screen.emit(.active)
        var next: [AIActivity] = []
        while next.first?.turnDuration == nil || next.first?.state == .working {
            next = try #require(await iterator.next())
        }

        #expect(next.map(\.turnDuration) == [75])
    }

    private func repository() -> FileAIActivityRepository {
        FileAIActivityRepository(
            claudeSessions: directory.url.appendingPathComponent("sessions"),
            claudeProjects: directory.url.appendingPathComponent("projects"),
            copilotSessions: directory.url.appendingPathComponent("session-state"),
            screen: screen,
            processes: SystemAIActivityProcessProbe(),
            pause: { _, _ in await Task.yield() },
            timeZone: .current
        )
    }

    private func writeSession() throws -> URL {
        try writeSessionFile(status: "busy")
        return try directory.write([Lines.claudePrompt, Lines.claudeToolCall].joined(separator: "\n") + "\n", to: "projects/-Users-alex-Projects-example-app/\(Self.sessionID).jsonl")
    }

    private func writeSessionFile(status: String) throws {
        let text = #"{"pid":\#(getpid()),"sessionId":"\#(Self.sessionID)","cwd":"/Users/alex/Projects/example-app","kind":"interactive","entrypoint":"cli","status":"\#(status)","statusUpdatedAt":1796461275000}"#
        _ = try directory.write(text, to: "sessions/\(getpid()).json")
    }

    private func append(_ lines: [String], to file: URL) throws {
        let handle = try FileHandle(forWritingTo: file)
        try handle.seekToEnd()
        try handle.write(contentsOf: Data((lines.joined(separator: "\n") + "\n").utf8))
        try handle.close()
    }
}
