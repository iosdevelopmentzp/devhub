import DevHubDomain
import DevHubUI
import Testing
@testable import DevHubPresentation

@Suite struct LogsToolbarMapperTests {
    private func stream(lines: [AppLogLine] = [], pending: [AppLogLine] = [], isPaused: Bool = false, dropped: Int = 0) -> LogStream {
        var stream = LogStream(id: "sim", name: "iPhone 17", process: "App", subsystem: "", minimumLevel: .debug)
        stream.lines = lines
        stream.pending = pending
        stream.isPaused = isPaused
        stream.dropped = dropped
        return stream
    }

    @Test func pendingLinesShowOnlyWhilePaused() {
        let line = AppLogLine(id: 1, date: nil, level: .info, category: "", message: "a")
        let running = LogsToolbarMapper.model(stream: stream(pending: [line]), visibleLineCount: 0)
        let pausedEmpty = LogsToolbarMapper.model(stream: stream(isPaused: true), visibleLineCount: 0)
        let pausedWaiting = LogsToolbarMapper.model(stream: stream(pending: [line, line], isPaused: true), visibleLineCount: 0)

        #expect(running.isPaused == false)
        #expect(running.pendingText == nil)
        #expect(running.pauseHint.hasPrefix("Pause"))
        #expect(pausedEmpty.isPaused)
        #expect(pausedEmpty.pendingText == nil)
        #expect(pausedEmpty.pauseHint == "Resume the list")
        #expect(pausedWaiting.pendingText == "2 new")
        #expect(pausedWaiting.pauseHint == "Resume and show 2 new lines")
    }

    @Test func levelMenuListsFourLevelsAndNamesTheChosenOne() {
        let model = LogsToolbarMapper.model(stream: stream(), visibleLineCount: 0)

        #expect(model.levelOptions.map(\.id) == [.debug, .info, .notice, .error])
        #expect(model.levelOptions.map(\.title) == ["All", "Info+", "Default+", "Errors"])
        #expect(model.levelTitle == "Level: All")
    }

    @Test(arguments: [
        (AppLogLine.Level.debug, "All"),
        (.info, "Info+"),
        (.notice, "Default+"),
        (.error, "Errors"),
        (.fault, "Errors"),
    ])
    func levelTitleFollowsTheMinimumLevel(level: AppLogLine.Level, title: String) {
        var stream = stream()
        stream.minimumLevel = level

        #expect(LogsToolbarMapper.levelTitle(for: level) == title)
        #expect(LogsToolbarMapper.model(stream: stream, visibleLineCount: 0).levelTitle == "Level: \(title)")
    }

    @Test func copyAndClearNeedLines() {
        let line = AppLogLine(id: 1, date: nil, level: .info, category: "", message: "a")
        let empty = LogsToolbarMapper.model(stream: stream(), visibleLineCount: 0)
        let three = LogsToolbarMapper.model(stream: stream(lines: [line, line, line]), visibleLineCount: 3)
        let waiting = LogsToolbarMapper.model(stream: stream(pending: [line], isPaused: true), visibleLineCount: 0)

        #expect(empty.canCopy == false)
        #expect(empty.canClear == false)
        #expect(empty.copyLabel == "0 log lines")
        #expect(three.canCopy)
        #expect(three.canClear)
        #expect(three.copyLabel == "3 log lines")
        #expect(waiting.canClear)
    }

    @Test func countsAndDroppedLines() {
        let line = AppLogLine(id: 1, date: nil, level: .info, category: "", message: "a")

        #expect(LogsToolbarMapper.model(stream: stream(lines: [line, line]), visibleLineCount: 1).lineCountText == "1 of 2 lines")
        #expect(LogsToolbarMapper.model(stream: stream(), visibleLineCount: 0).droppedText == nil)
        #expect(LogsToolbarMapper.model(stream: stream(dropped: 12), visibleLineCount: 0).droppedText == "12 dropped")
    }

    @Test func transcriptJoinsLevelCategoryAndMessage() {
        let lines = [
            AppLogLine(id: 1, date: nil, level: .error, category: "Net", message: "Lost connection"),
            AppLogLine(id: 2, date: nil, level: .notice, category: "", message: "Started")
        ]

        #expect(LogsToolbarMapper.transcript(for: lines) == "Error\tNet\tLost connection\nDefault\t\tStarted")
        #expect(LogsToolbarMapper.transcript(for: []) == "")
    }
}
