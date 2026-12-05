import Foundation
import DevHubDomain
import DevHubUI

enum LogsToolbarMapper {
    static let levelOptions: [LogsToolbarModel.LevelOption] = [
        LogsToolbarModel.LevelOption(id: .debug, title: "All"),
        LogsToolbarModel.LevelOption(id: .info, title: "Info+"),
        LogsToolbarModel.LevelOption(id: .notice, title: "Default+"),
        LogsToolbarModel.LevelOption(id: .error, title: "Errors")
    ]

    static func model(stream: LogStream, visibleLineCount: Int) -> LogsToolbarModel {
        let pendingCount = stream.isPaused ? stream.pending.count : 0
        return LogsToolbarModel(
            levelOptions: levelOptions,
            levelTitle: "Level: \(levelTitle(for: stream.minimumLevel))",
            isPaused: stream.isPaused,
            pauseHint: pauseHint(isPaused: stream.isPaused, pendingCount: pendingCount),
            pendingText: pendingCount > 0 ? "\(pendingCount) new" : nil,
            canCopy: visibleLineCount > 0,
            copyLabel: CountText.invariant(visibleLineCount, "log lines"),
            canClear: stream.lines.isEmpty == false || stream.pending.isEmpty == false,
            lineCountText: "\(visibleLineCount) of \(CountText.count(stream.lines.count, "line"))",
            droppedText: stream.dropped > 0 ? "\(stream.dropped) dropped" : nil
        )
    }

    static func levelTitle(for level: AppLogLine.Level) -> String {
        levelOptions.last { $0.id <= level }?.title ?? LogLineRowMapper.title(for: level)
    }

    static func transcript(for lines: [AppLogLine]) -> String {
        lines
            .map { "\(LogLineRowMapper.title(for: $0.level))\t\($0.category)\t\($0.message)" }
            .joined(separator: "\n")
    }

    private static func pauseHint(isPaused: Bool, pendingCount: Int) -> String {
        guard isPaused else { return "Pause: freeze the list to read it. New lines wait and appear when you resume." }
        guard pendingCount > 0 else { return "Resume the list" }
        return "Resume and show \(CountText.count(pendingCount, "new line"))"
    }
}
