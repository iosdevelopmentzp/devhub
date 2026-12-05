import DevHubTestSupport
import Foundation
import Testing
@testable import DevHubDomain

@Suite struct StartAISessionUseCaseTests {
    private let folder = "/sessions/example-app/2026-12-05-101500-buildErrors-111111"

    private func useCase(_ ports: Ports) -> StartAISessionUseCase {
        StartAISessionUseCase(folders: ports.aiSessionFolders, opener: ports.opener)
    }

    @Test func theStepsRunInOrderAndTheTerminalGetsTheCommand() async throws {
        let (ports, spies) = Ports.spies()
        let steps = StepRecorder()

        let result = try await useCase(ports).execute(AILaunchFixture.plan(), checkout: { "/repo" }, onStep: { await steps.add($0) })

        #expect(await steps.all == [.checkout, .writing, .opening])
        #expect(spies.aiSessionFolders.calls.map(\.name) == ["create", "writeLines", "write", "write"])
        #expect(spies.aiSessionFolders.calls.first == .create(projectFolder: "example-app", name: "2026-12-05-101500-buildErrors-111111"))
        #expect(spies.aiSessionFolders.calls[1] == .writeLines(["line 1", "token=abc", "line 3"], name: "build.log", folder: folder))
        #expect(spies.opener.calls == [.runInTerminal("cmux", path: "/repo", command: #"claude --add-dir '\#(folder)' --name 'Fix build · feature/ABC-123-short-title' --session-id '11111111-2222-3333-4444-555555555555' "$(cat '\#(folder)/prompt.md')""#)])
        #expect(result.record.sessionID == "11111111-2222-3333-4444-555555555555")
        #expect(result.record.checkoutPath == "/repo")
        #expect(result.record.folder == folder)
        #expect(result.attachmentCount == 1)
    }

    @Test func thePromptHasTheFactsTheInstructionAndTheLogPath() async throws {
        let (ports, spies) = Ports.spies()

        _ = try await useCase(ports).execute(AILaunchFixture.plan(), checkout: { "/repo" }, onStep: { _ in })

        let prompt = try #require(spies.aiSessionFolders.writtenTexts["prompt.md"])
        #expect(prompt.hasPrefix("# Build errors of ExampleApp in ~/repo"))
        #expect(prompt.contains("## What to do\n\nMake the build of ExampleApp pass in this checkout."))
        #expect(prompt.contains("## Attachments\n\n- `\(folder)/build.log`: build log, 3 lines, secrets masked"))
        let manifest = try #require(spies.aiSessionFolders.writtenTexts["launch.json"])
        #expect(manifest.contains(#""touchpoint" : "buildErrors""#))
        #expect(manifest.contains(#""how" : "file""#))
    }

    @Test func copilotHasNoSessionIDAndACommandWithoutFlagsPassesNone() async throws {
        let (ports, spies) = Ports.spies()

        let copilot = try await useCase(ports).execute(AILaunchFixture.plan(tool: .copilot, template: AILaunchCommandPolicy.defaultCopilotCommand), checkout: { "/repo" }, onStep: { _ in })
        let plain = try await useCase(ports).execute(AILaunchFixture.plan(template: #"claude "$(cat {prompt})""#), checkout: { "/repo" }, onStep: { _ in })

        #expect(copilot.record.sessionID == nil)
        #expect(plain.record.sessionID == nil)
        #expect(spies.opener.calls.last == .runInTerminal("cmux", path: "/repo", command: #"claude "$(cat '\#(folder)/prompt.md')""#))
    }

    @Test func aFailedCheckoutStopsBeforeTheFolder() async {
        let (ports, spies) = Ports.spies()

        await #expect(throws: AILaunchError.checkout(TestError.scripted("no worktree").localizedDescription)) {
            try await useCase(ports).execute(AILaunchFixture.plan(), checkout: { throw TestError.scripted("no worktree") }, onStep: { _ in })
        }
        #expect(spies.aiSessionFolders.calls.isEmpty)
        #expect(spies.opener.calls.isEmpty)
    }

    @Test func aFailedWriteRemovesTheFolderAndOpensNoTerminal() async {
        let (ports, spies) = Ports.spies()
        spies.aiSessionFolders.writeError = TestError.scripted("disk full")

        await #expect(throws: AILaunchError.prepare(TestError.scripted("disk full").localizedDescription)) {
            try await useCase(ports).execute(AILaunchFixture.plan(), checkout: { "/repo" }, onStep: { _ in })
        }
        #expect(spies.aiSessionFolders.calls.last == .remove([folder]))
        #expect(spies.opener.calls.isEmpty)
    }

    @Test func aTerminalFailureRemovesTheFolder() async {
        let (ports, spies) = Ports.spies()
        spies.opener.runInTerminalResult = "cmux is not installed"

        await #expect(throws: AILaunchError.terminal(app: "cmux", message: "cmux is not installed")) {
            try await useCase(ports).execute(AILaunchFixture.plan(), checkout: { "/repo" }, onStep: { _ in })
        }
        #expect(spies.aiSessionFolders.calls.last == .remove([folder]))
    }

    @Test func anOversizedCrashReportIsSentAsALink() async throws {
        let (ports, spies) = Ports.spies()
        spies.aiSessionFolders.oversizedSources = ["/reports/a.ips"]
        let request = AILaunchFixture.request(touchpoint: .crash, attachments: [AIAttachment(kind: .crashReport, title: "crash report", fileName: "crash.ips", content: .file("/reports/a.ips"))])

        _ = try await useCase(ports).execute(AILaunchFixture.plan(request: request), checkout: { "/repo" }, onStep: { _ in })

        #expect(spies.aiSessionFolders.calls.contains(.copy("/reports/a.ips", name: "crash.ips", folder: folder, redacting: true, byteLimit: 2 * 1024 * 1024)))
        #expect(spies.aiSessionFolders.writtenTexts["prompt.md"]?.contains("- crash report: /reports/a.ips") == true)
    }

    @MainActor
    @Test func calledFromTheMainActorTheFilesAndTheTerminalRunOffIt() async throws {
        let (ports, spies) = Ports.spies()

        _ = try await useCase(ports).execute(AILaunchFixture.plan(), checkout: { "/repo" }, onStep: { _ in })

        #expect(spies.aiSessionFolders.calls.isEmpty == false)
        #expect(spies.aiSessionFolders.mainThreadCalls == 0)
        #expect(spies.opener.mainThreadCalls == 0)
    }

    @Test func aNewSessionWithoutAPromptStartsTheToolWithItsFlagsOnly() async throws {
        let (ports, spies) = Ports.spies()
        let request = AILaunchRequest(touchpoint: .session, problemKey: "session:/repo", subject: "main", checkout: .path("/repo"))

        let result = try await StartAISessionUseCase(folders: ports.aiSessionFolders, opener: ports.opener).execute(AILaunchFixture.plan(request: request), checkout: { "/repo" }, onStep: { _ in })

        #expect(spies.aiSessionFolders.writtenTexts["prompt.md"] == nil)
        #expect(spies.opener.calls == [.runInTerminal("cmux", path: "/repo", command: "claude --add-dir '\(folder)' --name 'Fix build · feature/ABC-123-short-title' --session-id '11111111-2222-3333-4444-555555555555'")])
        #expect(result.record.sessionID == "11111111-2222-3333-4444-555555555555")
    }

    @Test func thePromptForCopyIsBuiltWithoutWriting() async {
        let (ports, spies) = Ports.spies()

        let prompt = await useCase(ports).prompt(for: AILaunchFixture.plan())

        #expect(prompt.text.contains("- `build.log`: build log, 3 lines, secrets masked"))
        #expect(spies.aiSessionFolders.calls.isEmpty)
    }
}

private actor StepRecorder {
    private(set) var all: [AILaunchStep] = []

    func add(_ step: AILaunchStep) {
        all.append(step)
    }
}

private extension SpyAISessionFolderRepository.Call {
    var name: String {
        switch self {
        case .create: "create"
        case .write: "write"
        case .writeLines: "writeLines"
        case .copy: "copy"
        case .remove: "remove"
        case .folders: "folders"
        }
    }
}
