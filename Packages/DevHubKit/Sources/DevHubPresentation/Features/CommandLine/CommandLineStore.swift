import Foundation
import Observation
import DevHubDomain

@MainActor
@Observable
final class CommandLineStore {
    var draft = ""
    private(set) var current: CommandLineRun?
    private(set) var lines: [String] = []
    private(set) var receivedLineCount = 0
    private(set) var history: [String]
    private(set) var focusRequest = 0

    @ObservationIgnored private let runner: any CommandLineRunning
    @ObservationIgnored private let environment: CommandLineEnvironment
    @ObservationIgnored private let activity: ActivityLog
    @ObservationIgnored private let events: AppEvents
    @ObservationIgnored private let store: any KeyValueStore
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private var historyIndex: Int?
    @ObservationIgnored private var draftBeforeHistory = ""

    init(runner: any CommandLineRunning, environment: CommandLineEnvironment, activity: ActivityLog, events: AppEvents, store: any KeyValueStore, now: @escaping () -> Date) {
        self.runner = runner
        self.environment = environment
        self.activity = activity
        self.events = events
        self.store = store
        self.now = now
        history = store.decode([String].self, forKey: Keys.history) ?? []
    }

    var isRunning: Bool {
        current?.status == .running
    }

    var location: CommandLineLocation {
        environment.location
    }

    func submit() {
        run(draft)
    }

    func run(_ command: String) {
        guard isRunning == false else {
            draft = command
            return
        }
        let location = environment.location
        guard let request = CommandLinePolicy.request(command: command, folder: location.folder, context: environment.context(at: location)) else { return }
        history = CommandLinePolicy.appending(request.command, to: history)
        store.encode(history, forKey: Keys.history)
        draft = ""
        historyIndex = nil
        lines = []
        receivedLineCount = 0
        let run = CommandLineRun(id: UUID(), command: request.command, folder: request.folder, branch: location.branch, startedAt: now(), finishedAt: nil, status: .running)
        current = run
        task = Task { [weak self] in
            guard let self else { return }
            let status = await consume(request)
            finish(run.id, status: status)
        }
    }

    func stop() {
        task?.cancel()
    }

    func clear() {
        guard isRunning == false else { return }
        current = nil
        lines = []
        receivedLineCount = 0
    }

    func showOlderCommand() {
        guard history.isEmpty == false else { return }
        if historyIndex == nil {
            draftBeforeHistory = draft
        }
        let index = max((historyIndex ?? history.count) - 1, 0)
        historyIndex = index
        draft = history[index]
    }

    func showNewerCommand() {
        guard let index = historyIndex else { return }
        guard index + 1 < history.count else {
            historyIndex = nil
            draft = draftBeforeHistory
            return
        }
        historyIndex = index + 1
        draft = history[index + 1]
    }

    func requestFocus() {
        focusRequest += 1
    }

    private func consume(_ request: CommandLineRequest) async -> CommandLineRun.Status {
        var exitCode: Int32?
        do {
            for try await event in runner.run(request) {
                switch event {
                case let .output(chunk):
                    append(chunk)
                case let .exited(code):
                    exitCode = code
                }
            }
        } catch {
            return Task.isCancelled ? .stopped : .failed(error.localizedDescription)
        }
        guard let exitCode else { return .stopped }
        return .exited(exitCode)
    }

    private func append(_ chunk: [String]) {
        receivedLineCount += chunk.count
        lines = CommandLinePolicy.keepingLast(lines, adding: chunk)
    }

    private func finish(_ id: CommandLineRun.ID, status: CommandLineRun.Status) {
        guard var run = current, run.id == id else { return }
        run.status = status
        run.finishedAt = now()
        current = run
        task = nil
        let program = run.command.split(whereSeparator: \.isWhitespace).first.map(String.init) ?? run.command
        switch status {
        case let .exited(code) where code != 0:
            activity.log("\(program) exited with code \(code)", detail: run.folder.abbreviatingHome, outcome: .failure)
        case let .failed(message):
            activity.log("Could not run \(program)", detail: message, outcome: .failure)
            return
        case .running, .exited, .stopped:
            break
        }
        guard CommandLinePolicy.changesRepository(run.command) else { return }
        events.post(.branchesChanged)
    }

    private enum Keys {
        static let history = "commandLine.history"
    }
}
