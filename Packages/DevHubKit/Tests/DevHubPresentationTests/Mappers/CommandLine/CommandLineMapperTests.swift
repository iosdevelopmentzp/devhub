import DevHubDomain
import DevHubUI
import Foundation
import Testing
@testable import DevHubPresentation

@Suite struct CommandLineMapperTests {
    private let location = CommandLineLocation(folder: "/Users/alex/Projects/example-app", branch: "feature/ABC-123-short-title")
    private let start = Date(timeIntervalSince1970: 1_800_000_000)

    private func run(_ status: CommandLineRun.Status, finished: Bool = true) -> CommandLineRun {
        CommandLineRun(id: UUID(), command: "git log -3", folder: location.folder, branch: location.branch, startedAt: start, finishedAt: finished ? start.addingTimeInterval(2) : nil, status: status)
    }

    private func model(_ run: CommandLineRun?, lines: [String] = [], received: Int? = nil, draft: String = "") -> CommandLineModel {
        CommandLineMapper.model(run: run, lines: lines, receivedLineCount: received ?? lines.count, location: location, draft: draft)
    }

    @Test func idleShowsTheLocationAndTheStaticHint() {
        let model = model(nil)

        #expect(model.folderPath == "/Users/alex/Projects/example-app")
        #expect(model.branchText == "feature/ABC-123-short-title")
        #expect(model.locationHint.contains("zsh -c"))
        #expect(model.commandText == nil)
        #expect(model.statusText == nil)
        #expect(model.emptyText.contains("↑"))
        #expect(model.inputHint == CommandLineMapper.idleHint)
        #expect(model.inputHintTint == .secondary)
        #expect(model.canRun == false)
        #expect(model.canClear == false)
    }

    @Test func aDraftCanRun() {
        #expect(model(nil, draft: "git status").canRun)
    }

    @Test func anInteractiveDraftShowsAWarning() {
        let model = model(nil, draft: "git rebase -i origin/main")

        #expect(model.inputHint == CommandLineMapper.interactiveHint)
        #expect(model.inputHintTint == .orange)
        #expect(model.inputHintIcon == "exclamationmark.triangle.fill")
    }

    @Test func runningShowsTheCommandAndCannotRunOrClear() {
        let model = model(run(.running, finished: false), draft: "ls")

        #expect(model.commandText == "$ git log -3")
        #expect(model.statusText == "Running…")
        #expect(model.isRunning)
        #expect(model.canRun == false)
        #expect(model.canClear == false)
        #expect(model.emptyText == "Waiting for output…")
    }

    @Test func successShowsExitCodeZeroInGreen() throws {
        let model = model(run(.exited(0)), lines: ["one", "two"])

        let status = try #require(model.statusText)
        #expect(status.hasPrefix("Exit code 0 · "))
        #expect(model.statusTint == .green)
        #expect(model.statusIcon == "checkmark.circle.fill")
        #expect(model.output == "one\ntwo")
        #expect(model.canClear)
    }

    @Test func failureShowsTheExitCodeInRed() throws {
        let model = model(run(.exited(128)))

        #expect(try #require(model.statusText).hasPrefix("Exit code 128"))
        #expect(model.statusTint == .red)
        #expect(model.emptyText == "The command printed nothing.")
    }

    @Test func stoppedIsOrange() throws {
        let model = model(run(.stopped))

        #expect(try #require(model.statusText).hasPrefix("Stopped"))
        #expect(model.statusTint == .orange)
    }

    @Test func failedToStartShowsTheMessage() {
        let model = model(run(.failed("zsh not found")))

        #expect(model.statusText == "Could not start: zsh not found")
        #expect(model.statusTint == .red)
    }

    @Test func droppedLinesAreCounted() {
        let model = model(run(.exited(0)), lines: ["4999", "5000"], received: 7_000)

        #expect(model.truncationText?.hasPrefix("Showing the last 2 of 7000 lines.") == true)
    }

    @Test func allLinesShownHasNoTruncationText() {
        #expect(model(run(.exited(0)), lines: ["one"]).truncationText == nil)
    }

    @Test func noBranchOutsideAProject() {
        let model = CommandLineMapper.model(run: nil, lines: [], receivedLineCount: 0, location: CommandLineLocation(folder: "/Users/alex", branch: nil), draft: "")

        #expect(model.branchText == nil)
        #expect(model.locationHint.contains(" on ") == false)
    }
}
