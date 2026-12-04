import Foundation
import DevHubDomain
import DevHubUI

struct CommandLineModel: Equatable {
    var folderText: String
    var folderPath: String
    var branchText: String?
    var locationHint: String
    var commandText: String?
    var output: String
    var emptyText: String
    var truncationText: String?
    var statusText: String?
    var statusIcon: String?
    var statusTint: Tint
    var statusHint: String?
    var isRunning: Bool
    var canRun: Bool
    var canClear: Bool
    var inputHint: String
    var inputHintTint: Tint
    var inputHintIcon: String

    static let preview = CommandLineMapper.model(
        run: CommandLineRun(
            id: UUID(),
            command: "git log --oneline -4",
            folder: "/Users/alex/Projects/example-app",
            branch: "feature/ABC-123-short-title",
            startedAt: Date(timeIntervalSince1970: 0),
            finishedAt: Date(timeIntervalSince1970: 0.4),
            status: .exited(0)
        ),
        lines: [
            "a1b2c3d (HEAD -> feature/ABC-123-short-title) ABC-123 Add the login screen",
            "d4e5f6a (origin/main, main) Update the build settings",
            "0b1c2d3 Fix the crash on start",
            "9e8f7a6 Add the settings screen",
        ],
        receivedLineCount: 4,
        location: CommandLineLocation(folder: "/Users/alex/Projects/example-app", branch: "feature/ABC-123-short-title"),
        draft: ""
    )
}
