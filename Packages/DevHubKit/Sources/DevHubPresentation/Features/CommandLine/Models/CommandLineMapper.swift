import Foundation
import DevHubDomain
import DevHubUI

enum CommandLineMapper {
    static let idleHint = "No keyboard input here: interactive commands (git rebase -i, an editor, a password prompt) do not work. Use Open in Terminal for them."
    static let interactiveHint = "This command waits for input, so it can fail here. Run it in Terminal instead."

    static func model(run: CommandLineRun?, lines: [String], receivedLineCount: Int, location: CommandLineLocation, draft: String) -> CommandLineModel {
        let looksInteractive = CommandLinePolicy.looksInteractive(draft)
        let isRunning = run?.status == .running
        let status = run.map(status(for:))
        return CommandLineModel(
            folderText: location.folder.abbreviatingHome,
            folderPath: location.folder,
            branchText: location.branch,
            locationHint: locationHint(location),
            commandText: run.map { "$ \($0.command)" },
            output: lines.joined(separator: "\n"),
            emptyText: emptyText(run: run),
            truncationText: truncationText(shown: lines.count, received: receivedLineCount),
            statusText: status?.text,
            statusIcon: status?.icon,
            statusTint: status?.tint ?? .secondary,
            statusHint: status?.hint,
            isRunning: isRunning,
            canRun: isRunning == false && draft.trimmed.isEmpty == false,
            canClear: isRunning == false && run != nil,
            inputHint: looksInteractive ? interactiveHint : idleHint,
            inputHintTint: looksInteractive ? .orange : .secondary,
            inputHintIcon: looksInteractive ? "exclamationmark.triangle.fill" : "keyboard.badge.ellipsis"
        )
    }

    private static func locationHint(_ location: CommandLineLocation) -> String {
        let branch = location.branch.map { " on \($0)" } ?? ""
        return "Commands run with zsh -c in \(location.folder)\(branch), with the DEVHUB_* variables of scripts. Click to copy the folder"
    }

    private static func emptyText(run: CommandLineRun?) -> String {
        guard let run else { return "Type a command and press Return. ↑ and ↓ show earlier commands." }
        return run.status == .running ? "Waiting for output…" : "The command printed nothing."
    }

    private static func truncationText(shown: Int, received: Int) -> String? {
        guard received > shown else { return nil }
        return "Showing the last \(shown) of \(received) lines. To see the first lines, add -n 50 or | head -50 to the command."
    }

    private static func status(for run: CommandLineRun) -> (text: String, icon: String, tint: Tint, hint: String) {
        let duration = run.finishedAt.map { DurationFormat.text($0.timeIntervalSince(run.startedAt)) }
        switch run.status {
        case .running:
            return ("Running…", "circle.dotted", .blue, "The command is running. Stop sends SIGTERM to it and to every process it started")
        case .exited(0):
            return (["Exit code 0", duration].compactMap { $0 }.joined(separator: " · "), "checkmark.circle.fill", .green, "The command finished without an error")
        case let .exited(code):
            return (["Exit code \(code)", duration].compactMap { $0 }.joined(separator: " · "), "xmark.circle.fill", .red, "The command failed with exit code \(code)")
        case .stopped:
            return (["Stopped", duration].compactMap { $0 }.joined(separator: " · "), "stop.circle.fill", .orange, "You stopped the command")
        case let .failed(message):
            return ("Could not start: \(message)", "exclamationmark.triangle.fill", .red, message)
        }
    }
}
