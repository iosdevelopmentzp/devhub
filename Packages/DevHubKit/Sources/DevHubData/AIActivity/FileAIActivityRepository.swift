import Foundation
import DevHubDomain

actor FileAIActivityRepository: AIActivityRepository {
    typealias Pause = @Sendable (_ interval: TimeInterval, _ tolerance: TimeInterval) async throws -> Void

    private struct ClaudeEntry {
        var stamp: AIActivityFileStamp
        var file: AIActivitySessionFile?
        var isGone = false
        var transcript: URL?
        var reader = AIActivityTailReader()
        var turn = AIActivityTurn()
    }

    private struct CopilotEntry {
        let events: URL
        let name: String
        let folder: String
        var reader = AIActivityTailReader()
        var turn = AIActivityTurn()
    }

    private enum LoopEvent {
        case tick(full: Bool)
        case screen(ScreenState)
    }

    private let claudeSessions: URL
    private let claudeProjects: URL
    private let copilotSessions: URL
    private let screen: any ScreenStateRepository
    private let processes: any AIActivityProcessProbing
    private let pause: Pause
    private let timeZone: TimeZone

    private var claude: [String: ClaudeEntry] = [:]
    private var copilot: [String: CopilotEntry] = [:]
    private var lastScan: Date?

    init(
        claudeSessions: URL,
        claudeProjects: URL,
        copilotSessions: URL,
        screen: any ScreenStateRepository,
        processes: any AIActivityProcessProbing,
        pause: @escaping Pause,
        timeZone: TimeZone
    ) {
        self.claudeSessions = claudeSessions
        self.claudeProjects = claudeProjects
        self.copilotSessions = copilotSessions
        self.screen = screen
        self.processes = processes
        self.pause = pause
        self.timeZone = timeZone
    }

    static func sleep(_ interval: TimeInterval, tolerance: TimeInterval) async throws {
        try await Task.sleep(for: .seconds(interval), tolerance: .seconds(tolerance))
    }

    nonisolated func activities() -> AsyncStream<[AIActivity]> {
        AsyncStream(bufferingPolicy: .bufferingNewest(1)) { continuation in
            let task = Task {
                await self.run(continuation)
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    func snapshot(full: Bool, now: Date) -> [AIActivity] {
        let rescan = full || AIActivityPollPolicy.needsRescan(lastScan: lastScan, now: now)
        if rescan {
            lastScan = now
        }
        let facts = claudeFacts(rescan: rescan) + copilotFacts(rescan: rescan, now: now)
        return facts
            .compactMap { AIActivityPolicy.activity(for: $0, now: now) }
            .sorted { $0.changedAt != $1.changedAt ? $0.changedAt > $1.changedAt : $0.id < $1.id }
    }

    func lastFileChange() -> Date? {
        let claudeDates = claude.values.filter { $0.isGone == false }.flatMap { [$0.stamp.modified, $0.reader.stamp?.modified].compactMap { $0 } }
        let copilotDates = copilot.values.compactMap { $0.reader.stamp?.modified }
        return (claudeDates + copilotDates).max()
    }

    // MARK: - Loop

    private func run(_ output: AsyncStream<[AIActivity]>.Continuation) async {
        let (events, input) = AsyncStream<LoopEvent>.makeStream()
        let screenTask = Task { [screen] in
            for await state in screen.states() {
                input.yield(.screen(state))
            }
        }
        var timer: Task<Void, Never>?
        defer {
            screenTask.cancel()
            timer?.cancel()
        }
        var screenState = ScreenState.active
        var delivered: [AIActivity]?
        var lastDelivery: Date?
        input.yield(.tick(full: true))
        for await event in events {
            var full = false
            switch event {
            case .tick(let isFull):
                full = isFull
            case .screen(let state):
                let woke = screenState.allowsReads == false && state.allowsReads
                screenState = state
                guard woke else {
                    if state.allowsReads == false {
                        timer?.cancel()
                    }
                    continue
                }
                full = true
            }
            guard screenState.allowsReads, Task.isCancelled == false else { continue }
            let now = Date()
            let list = snapshot(full: full, now: now)
            if list != delivered {
                let wait = AIActivityPollPolicy.delayBeforeDelivery(lastDelivery: lastDelivery, now: now)
                if wait > 0 {
                    try? await pause(wait, 0)
                }
                output.yield(list)
                delivered = list
                lastDelivery = Date()
            }
            timer?.cancel()
            guard let interval = AIActivityPollPolicy.interval(activities: list, lastFileChange: lastFileChange(), screen: screenState, now: now) else { continue }
            let tolerance = AIActivityPollPolicy.tolerance(for: interval)
            timer = Task { [pause] in
                do {
                    try await pause(interval, tolerance)
                } catch {
                    return
                }
                input.yield(.tick(full: false))
            }
        }
    }

    // MARK: - Claude Code

    private func claudeFacts(rescan: Bool) -> [AIActivityFacts] {
        if rescan {
            scanClaudeSessions()
        }
        var facts: [AIActivityFacts] = []
        for path in claude.keys.sorted() {
            guard var entry = claude[path], entry.isGone == false else { continue }
            let url = URL(fileURLWithPath: path)
            guard let stamp = AIActivityFileStamp.of(url) else {
                claude[path] = nil
                continue
            }
            let changed = stamp != entry.stamp
            if changed {
                entry = refreshed(entry, url: url, stamp: stamp)
            }
            guard let file = entry.file, file.isOneShot == false, processes.isRunning(file.processID, startedAt: file.processStart) else {
                entry.isGone = true
                claude[path] = entry
                continue
            }
            if entry.transcript == nil, rescan || changed {
                entry.transcript = AIActivityTranscriptLocator(root: claudeProjects).transcript(sessionID: file.sessionID, folder: file.folder)
            }
            if let transcript = entry.transcript {
                entry.turn = Self.advance(entry.turn, reader: &entry.reader, url: transcript, parse: AIActivityClaudeLineParser.records)
            }
            claude[path] = entry
            facts.append(AIActivityFacts(
                sessionID: file.sessionID,
                name: file.name ?? (file.folder as NSString).lastPathComponent,
                provider: .claude,
                folder: file.folder,
                processID: file.processID,
                process: .alive,
                report: file.report,
                turn: entry.turn,
                updatedAt: file.updatedAt ?? entry.stamp.modified
            ))
        }
        return facts
    }

    private func scanClaudeSessions() {
        let files = (try? FileManager.default.contentsOfDirectory(at: claudeSessions, includingPropertiesForKeys: nil)) ?? []
        let paths = Set(files.filter { $0.pathExtension == "json" }.map(\.path))
        claude = claude.filter { paths.contains($0.key) }
        for path in paths {
            let url = URL(fileURLWithPath: path)
            guard let stamp = AIActivityFileStamp.of(url) else { continue }
            guard let entry = claude[path] else {
                claude[path] = refreshed(ClaudeEntry(stamp: stamp), url: url, stamp: stamp)
                continue
            }
            if entry.stamp != stamp {
                claude[path] = refreshed(entry, url: url, stamp: stamp)
            }
        }
    }

    private func refreshed(_ entry: ClaudeEntry, url: URL, stamp: AIActivityFileStamp) -> ClaudeEntry {
        let file = (try? Data(contentsOf: url)).flatMap { AIActivitySessionFileParser.parse($0, timeZone: timeZone) }
        guard let file else {
            return ClaudeEntry(stamp: stamp, file: nil, isGone: false)
        }
        guard entry.file?.sessionID == file.sessionID else {
            return ClaudeEntry(stamp: stamp, file: file)
        }
        var next = entry
        next.stamp = stamp
        next.file = file
        next.isGone = false
        return next
    }

    // MARK: - Copilot CLI

    private func copilotFacts(rescan: Bool, now: Date) -> [AIActivityFacts] {
        if rescan {
            scanCopilotSessions(now: now)
        }
        var facts: [AIActivityFacts] = []
        for id in copilot.keys.sorted() {
            guard var entry = copilot[id] else { continue }
            entry.turn = Self.advance(entry.turn, reader: &entry.reader, url: entry.events, parse: AIActivityCopilotLineParser.records)
            copilot[id] = entry
            guard let stamp = entry.reader.stamp else { continue }
            facts.append(AIActivityFacts(
                sessionID: id,
                name: entry.name,
                provider: .copilot,
                folder: entry.folder,
                processID: nil,
                process: .unknown,
                report: nil,
                turn: entry.turn,
                updatedAt: stamp.modified
            ))
        }
        return facts
    }

    private func scanCopilotSessions(now: Date) {
        let folders = (try? FileManager.default.contentsOfDirectory(at: copilotSessions, includingPropertiesForKeys: nil)) ?? []
        var kept: [String: CopilotEntry] = [:]
        for folder in folders {
            let id = folder.lastPathComponent
            guard AIActivityTranscriptLocator.isSafe(id) else { continue }
            let events = folder.appendingPathComponent("events.jsonl")
            guard let stamp = AIActivityFileStamp.of(events),
                  now.timeIntervalSince(stamp.modified) < AIActivityPolicy.listWindowWithoutProcess else { continue }
            if let entry = copilot[id] {
                kept[id] = entry
            } else if let entry = Self.copilotEntry(folder: folder, events: events) {
                kept[id] = entry
            }
        }
        copilot = kept
    }

    private static func copilotEntry(folder: URL, events: URL) -> CopilotEntry? {
        guard let text = try? String(contentsOf: folder.appendingPathComponent("workspace.yaml"), encoding: .utf8) else { return nil }
        let values = WorkspaceYAMLParser.parse(text)
        guard let cwd = values["cwd"]?.trimmed, cwd.isEmpty == false else { return nil }
        let name = [values["name"], values["summary"]].compactMap { $0?.trimmed }.first { $0.isEmpty == false }
        return CopilotEntry(events: events, name: name ?? (cwd as NSString).lastPathComponent, folder: cwd)
    }

    // MARK: - Tail

    private static func advance(_ turn: AIActivityTurn, reader: inout AIActivityTailReader, url: URL, parse: (Data) -> [AIActivityRecord]) -> AIActivityTurn {
        guard let chunk = reader.read(url) else { return turn }
        let start = chunk.restarted ? AIActivityTurn() : turn
        return chunk.lines.flatMap(parse).reduce(start) { AIActivityPolicy.apply($1, to: $0) }
    }
}
