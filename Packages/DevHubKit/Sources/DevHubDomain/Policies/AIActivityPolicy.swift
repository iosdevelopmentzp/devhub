import Foundation

package enum AIActivityPolicy {
    package static let questionTools: Set<String> = ["AskUserQuestion", "ExitPlanMode", "ask_user", "exit_plan_mode"]
    package static let permissionWaits: Set<String> = ["permission prompt", "sandbox request", "worker request", "goal proposal"]
    package static let answerWaits: Set<String> = ["input needed"]
    package static let localDialogWait = "dialog open"
    package static let guessDelay: TimeInterval = 15
    package static let finishedFor: TimeInterval = 10 * 60
    package static let closeAfterSilence: TimeInterval = 10 * 60
    package static let listWindowWithoutProcess: TimeInterval = 60 * 60

    private struct Decision {
        var state: AIActivityState
        var isGuess = false
        var changedAt: Date
    }

    package static func apply(_ record: AIActivityRecord, to turn: AIActivityTurn) -> AIActivityTurn {
        var next = turn
        let at = record.date
        next.lastRecordAt = max(turn.lastRecordAt ?? at, at)
        switch record {
        case .prompt:
            next = AIActivityTurn(startedAt: at, isRunning: true, runningSince: at, isShutDown: turn.isShutDown, lastRecordAt: next.lastRecordAt)
        case .toolCall(let id, let name, _):
            run(&next, at: at)
            next.openTools.append(AIActivityTool(id: id, name: name, startedAt: at))
        case .toolResult(let id, _):
            next.openTools.removeAll { $0.id == id }
        case .reply:
            run(&next, at: at)
            next.hasReplied = true
        case .stepEnd:
            guard next.isRunning, next.hasReplied else { break }
            end(&next, at: at, duration: nil)
        case .turnEnd(_, let duration):
            end(&next, at: at, duration: duration)
        case .permissionRequested(let id, _):
            run(&next, at: at)
            next.openPermissions[id] = at
        case .permissionAnswered(let id, _):
            next.openPermissions[id] = nil
        case .interrupted:
            end(&next, at: at, duration: nil)
            next.wasInterrupted = true
        case .sessionStart:
            next.isShutDown = false
        case .shutdown:
            next.isShutDown = true
            next.isRunning = false
            next.openTools = []
            next.openPermissions = [:]
        case .activity:
            break
        }
        return next
    }

    package static func activity(for facts: AIActivityFacts, now: Date) -> AIActivity? {
        guard isListed(facts, now: now) else { return nil }
        let decision = decide(facts, now: now)
        let turn = facts.turn
        return AIActivity(
            id: facts.sessionID,
            name: facts.name,
            provider: facts.provider,
            folder: facts.folder,
            state: decision.state,
            isGuess: decision.isGuess,
            turnStartedAt: turn.startedAt,
            turnEndedAt: turn.isRunning ? nil : turn.endedAt,
            turnDuration: turn.isRunning ? nil : turn.duration,
            changedAt: decision.changedAt,
            processID: facts.processID
        )
    }

    private static func isListed(_ facts: AIActivityFacts, now: Date) -> Bool {
        guard facts.turn.isShutDown == false else { return false }
        switch facts.process {
        case .alive:
            return true
        case .gone:
            return false
        case .unknown:
            let last = facts.turn.lastRecordAt ?? facts.updatedAt
            return now.timeIntervalSince(last) < listWindowWithoutProcess
        }
    }

    private static func decide(_ facts: AIActivityFacts, now: Date) -> Decision {
        guard let report = facts.report else { return fromTurn(facts, now: now) }
        let reported = report.changedAt ?? facts.updatedAt
        switch report.status {
        case .busy:
            return Decision(state: .working, changedAt: reported)
        case .idle, .background:
            return settled(facts.turn, now: now, fallback: reported)
        case .waiting:
            guard let waitingFor = report.waitingFor else { return Decision(state: .unknown, changedAt: reported) }
            if permissionWaits.contains(waitingFor) {
                return Decision(state: .needsPermission, changedAt: reported)
            }
            if answerWaits.contains(waitingFor) {
                return Decision(state: .needsAnswer, changedAt: reported)
            }
            if waitingFor == localDialogWait {
                return fromTurn(facts, now: now)
            }
            return Decision(state: .unknown, changedAt: reported)
        case .unrecognized:
            return fromTurn(facts, now: now)
        }
    }

    private static func fromTurn(_ facts: AIActivityFacts, now: Date) -> Decision {
        let turn = facts.turn
        guard let last = turn.lastRecordAt else { return Decision(state: .unknown, changedAt: facts.updatedAt) }
        if let asked = turn.openPermissions.values.min() {
            return Decision(state: .needsPermission, changedAt: asked)
        }
        if let question = turn.openTools.last(where: { questionTools.contains($0.name) }) {
            return Decision(state: .needsAnswer, changedAt: question.startedAt)
        }
        guard turn.isRunning else { return settled(turn, now: now, fallback: last) }
        let silence = now.timeIntervalSince(last)
        if facts.process == .unknown, silence >= closeAfterSilence {
            return Decision(state: .idle, changedAt: last)
        }
        if facts.process == .alive, turn.openTools.isEmpty == false, silence >= guessDelay {
            return Decision(state: .needsPermission, isGuess: true, changedAt: last.addingTimeInterval(guessDelay))
        }
        return Decision(state: .working, changedAt: turn.startedAt ?? turn.runningSince ?? last)
    }

    private static func settled(_ turn: AIActivityTurn, now: Date, fallback: Date) -> Decision {
        guard let ended = turn.endedAt, turn.isRunning == false else { return Decision(state: .idle, changedAt: fallback) }
        if turn.wasInterrupted == false, now.timeIntervalSince(ended) < finishedFor {
            return Decision(state: .finished, changedAt: ended)
        }
        return Decision(state: .idle, changedAt: ended)
    }

    private static func run(_ turn: inout AIActivityTurn, at: Date) {
        guard turn.isRunning == false else { return }
        turn.isRunning = true
        turn.runningSince = at
        turn.endedAt = nil
        turn.duration = nil
        turn.hasReplied = false
        turn.wasInterrupted = false
    }

    private static func end(_ turn: inout AIActivityTurn, at: Date, duration: TimeInterval?) {
        turn.isRunning = false
        turn.endedAt = at
        turn.duration = duration ?? turn.startedAt.map { at.timeIntervalSince($0) }
        turn.openTools = []
        turn.openPermissions = [:]
        turn.wasInterrupted = false
    }
}
