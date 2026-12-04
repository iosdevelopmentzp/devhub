import DevHubDomain
import DevHubTestSupport
import Foundation
import Testing
@testable import DevHubData

@Suite(.tags(.integration)) struct ShellCommandLineRunnerIntegrationTests {
    private let recorder = SpyCommandRecorder()
    private let runner: ShellCommandLineRunner

    init() {
        runner = ShellCommandLineRunner(shell: ShellRunner(recorder: recorder), chunkInterval: .milliseconds(20))
    }

    @Test func streamsStdoutAndStderrThenTheExitCode() async throws {
        let (lines, exit) = try await run("echo out; echo err >&2; exit 3")

        #expect(lines == ["out", "err"])
        #expect(exit == 3)
    }

    @Test func runsInTheFolderWithTheEnvironment() async throws {
        let directory = try TemporaryDirectory()

        let (lines, _) = try await run("pwd; echo $GIT_PAGER $DEVHUB_BRANCH", folder: directory.url.path, environment: ["GIT_PAGER": "cat", "DEVHUB_BRANCH": "main"])

        #expect(lines.first.map(resolved) == resolved(directory.url.path))
        #expect(lines.last == "cat main")
    }

    @Test func aCommandThatReadsInputGetsEndOfFile() async throws {
        let (lines, exit) = try await run("read answer; echo \"got:$answer\"; cat")

        #expect(lines == ["got:"])
        #expect(exit == 0)
    }

    @Test func masksSecretsInTheOutputAndInTheCommandLog() async throws {
        let (lines, _) = try await run("echo token=abc123")

        #expect(lines == ["token=•••"])
        #expect(recorder.events.flatMap { $0.outputLines ?? [] }.contains("token=abc123") == false)
    }

    @Test func recordsTheCommandInTheCommandLog() async throws {
        _ = try await run("echo hello")

        #expect(recorder.events.first?.startedCommand == "zsh -c 'echo hello'")
        #expect(recorder.events.last?.stage == "finished")
    }

    @Test func cancellingStopsTheCommandAndItsChildren() async throws {
        let pause = "sleep 29.\(Int.random(in: 10_000...99_999))"
        let directory = try TemporaryDirectory()
        let request = CommandLineRequest(command: "echo started; \(pause); echo done", folder: directory.url.path, environment: [:])
        let started = CallbackRecorder<String>()
        let task = Task {
            for try await event in runner.run(request) {
                guard case let .output(chunk) = event else { continue }
                chunk.forEach(started.append)
            }
        }
        try await waitUntil { started.values.contains("started") }

        task.cancel()
        _ = await task.result

        try await waitUntil { recorder.events.last?.stage == "finished" }
        let left = try await ShellRunner(recorder: SpyCommandRecorder()).run("pgrep", ["-f", pause], cwd: nil)
        #expect(left.stdout.isEmpty)
    }

    private func run(_ command: String, folder: String = "/tmp", environment: [String: String] = [:]) async throws -> ([String], Int32?) {
        var lines: [String] = []
        var exit: Int32?
        for try await event in runner.run(CommandLineRequest(command: command, folder: folder, environment: environment)) {
            switch event {
            case let .output(chunk):
                lines += chunk
            case let .exited(code):
                exit = code
            }
        }
        return (lines, exit)
    }

    private func resolved(_ path: String) -> String {
        URL(fileURLWithPath: path).resolvingSymlinksInPath().path
    }
}
