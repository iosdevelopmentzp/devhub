import Foundation

package enum CIAutoRerunPolicy {
    package static let attemptChoices = [3, 5, 10, 20]
    package static let defaultMaxAttempts = 10
    package static let newWorkflowGrace: TimeInterval = 600

    package enum Decision: Hashable, Sendable {
        case handled
        case wait
        case rerun
        case diagnosticRetry
        case succeeded
        case cancelled
        case exhausted
        case stopped(String)
    }

    package enum Outcome: Hashable, Sendable {
        case wait
        case rerun
        case succeeded
        case cancelled
        case exhausted
        case stopped(String)
    }

    package static func decision(for workflow: CIWorkflow, plan: CIAutoRerunPlan, failure: CIFailureKind?, now: Date, allowsDiagnosticRetry: Bool = false) -> Decision {
        if plan.handledWorkflowIDs.contains(workflow.id) {
            guard let lastRerunAt = plan.lastRerunAt, now.timeIntervalSince(lastRerunAt) < newWorkflowGrace else { return .handled }
            return .wait
        }
        switch workflow.status {
        case .success, .skipped:
            return .succeeded
        case .failed:
            guard plan.attempts < plan.maxAttempts else { return .exhausted }
            guard plan.onlyFlaky else { return .rerun }
            guard let failure else { return .wait }
            if failure.isFlakyOnly { return .rerun }
            if case .unconfirmedTests = failure, allowsDiagnosticRetry, plan.usedDiagnosticRetry == false, workflow.runID != nil {
                return .diagnosticRetry
            }
            return .stopped(failure.reason)
        case .canceled:
            return .cancelled
        default:
            return .wait
        }
    }

    package static func current(_ workflows: [CIWorkflow]) -> [CIWorkflow] {
        workflows.filter { workflow in
            workflows.contains { isNewer($0, than: workflow) } == false
        }
    }

    package static func outcome(of decisions: [Decision]) -> Outcome {
        if decisions.contains(.exhausted) { return .exhausted }
        for decision in decisions {
            if case .stopped(let reason) = decision { return .stopped(reason) }
        }
        if decisions.contains(.cancelled) { return .cancelled }
        if decisions.contains(.rerun) || decisions.contains(.diagnosticRetry) { return .rerun }
        let open = decisions.filter { $0 != .handled }
        guard open.isEmpty == false, open.allSatisfy({ $0 == .succeeded }) else { return .wait }
        return .succeeded
    }

    private static func isNewer(_ other: CIWorkflow, than workflow: CIWorkflow) -> Bool {
        guard other.id != workflow.id, other.name == workflow.name else { return false }
        if let otherDate = other.createdAt, let date = workflow.createdAt {
            return otherDate > date
        }
        return isFinished(workflow.status) && isFinished(other.status) == false
    }

    private static func isFinished(_ status: CheckStatus) -> Bool {
        switch status {
        case .success, .failed, .canceled, .skipped:
            true
        default:
            false
        }
    }
}
