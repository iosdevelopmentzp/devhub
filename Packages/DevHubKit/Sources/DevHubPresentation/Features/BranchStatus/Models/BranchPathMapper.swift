import Foundation
import DevHubDomain
import DevHubUI

enum BranchPathMapper {

    static func steps(for status: BranchStatus, style: BranchPathStyle, words: CodeHostWords) -> [FlowStep] {
        let changes = changesStep(status)
        let push = pushStep(status)
        let request = requestStep(status, words: words)
        let checks = checksStep(status, words: words)
        switch style {
        case .full:
            return [changes, push, request, checks, reviewStep(status), mergeStep(status)]
        case .compact, .marks:
            let local = [titled(changes, "Local"), titled(push, "Remote"), request, titled(checks, "CI")]
            guard style == .marks, status.checks == .none else { return local }
            return Array(local.dropLast())
        }
    }

    // MARK: Steps

    private static func changesStep(_ status: BranchStatus) -> FlowStep {
        let step = { (detail: String, image: String, tint: Tint, state: FlowStepState) in
            FlowStep(id: "changes", title: "Changes", detail: detail, systemImage: image, tint: tint, state: state)
        }
        guard let local = status.local, let changed = local.changedFiles else { return step("", "pencil", .secondary, .unknown) }
        if let operation = local.operation {
            return step(operation.name, "exclamationmark.triangle", .red, .failed)
        }
        return changed == 0 ? step("clean", "checkmark", .green, .done) : step("\(changed) changed", "pencil", .blue, .current)
    }

    private static func pushStep(_ status: BranchStatus) -> FlowStep {
        let step = { (detail: String, image: String, tint: Tint, state: FlowStepState) in
            FlowStep(id: "push", title: "Push", detail: detail, systemImage: image, tint: tint, state: state)
        }
        guard let local = status.local else { return step("", "arrow.up", .secondary, .unknown) }
        guard status.branch != nil else { return step("detached", "arrow.up", .secondary, .idle) }
        if local.isUpstreamGone {
            return step("remote gone", "icloud.slash", .orange, .attention)
        }
        guard local.upstream != nil else { return step("not pushed", "arrow.up", .secondary, .idle) }
        switch (local.ahead, local.behind) {
        case (0, 0): return step("pushed", "checkmark", .green, .done)
        case (let ahead, 0): return step("\(ahead) to push", "arrow.up", .blue, .current)
        case (0, let behind): return step("\(behind) behind", "arrow.down", .orange, .attention)
        case (let ahead, let behind): return step("↑\(ahead) ↓\(behind)", "arrow.up.arrow.down", .orange, .attention)
        }
    }

    private static func requestStep(_ status: BranchStatus, words: CodeHostWords) -> FlowStep {
        let step = { (detail: String, tint: Tint, state: FlowStepState) in
            FlowStep(id: "request", title: words.shortRequest, detail: detail, systemImage: "arrow.triangle.pull", tint: tint, state: state)
        }
        switch status.request {
        case .unknown, .loading:
            return step("", .secondary, .unknown)
        case .none:
            return step("none", .secondary, .idle)
        case .failed:
            return step("not read", .orange, .attention)
        case .value(let request):
            let reference = words.reference(request.number)
            switch request.state {
            case .merged: return step("\(reference) merged", .purple, .done)
            case .opened where request.hasConflicts: return step("\(reference) conflicts", .red, .failed)
            case .opened where request.isDraft: return step("\(reference) draft", .gray, .current)
            case .opened: return step("\(reference) open", .blue, .current)
            default: return step("\(reference) \(request.state.name)", .secondary, .idle)
            }
        }
    }

    private static func checksStep(_ status: BranchStatus, words: CodeHostWords) -> FlowStep {
        let step = { (detail: String, image: String, tint: Tint, state: FlowStepState) in
            FlowStep(id: "checks", title: words.checksTitle, detail: detail, systemImage: image, tint: tint, state: state)
        }
        switch status.checks {
        case .unknown:
            return step("", "checkmark.seal", .secondary, .unknown)
        case .none:
            return step("none", "checkmark.seal", .secondary, .idle)
        case .value(let checks):
            switch checks.status {
            case .success: return step("passed", "checkmark", .green, .done)
            case .failed: return step(checks.failedCount.map { "\($0) failed" } ?? "failed", "xmark", .red, .failed)
            case .canceled: return step("cancelled", "xmark", .orange, .attention)
            case .manual: return step("manual", "hand.raised", .orange, .attention)
            case .skipped: return step("skipped", "forward", .secondary, .idle)
            case let other where PipelineStatePolicy.isActive(other): return step("running", "clock", .blue, .current)
            case let other: return step(other.name, "checkmark.seal", .secondary, .idle)
            }
        }
    }

    private static func reviewStep(_ status: BranchStatus) -> FlowStep {
        let step = { (detail: String, tint: Tint, state: FlowStepState) in
            FlowStep(id: "review", title: "Review", detail: detail, systemImage: "person.2", tint: tint, state: state)
        }
        switch status.request {
        case .unknown, .loading, .failed:
            return step("", .secondary, .unknown)
        case .none:
            return step("not yet", .secondary, .idle)
        case .value(let request):
            if request.state == .merged {
                return step("done", .green, .done)
            }
            guard request.state == .opened else { return step("closed", .secondary, .idle) }
            if request.changesRequested > 0 {
                return step("changes requested", .orange, .attention)
            }
            return request.approvals > 0 ? step("\(request.approvals) approved", .green, .done) : step("waiting", .blue, .current)
        }
    }

    private static func mergeStep(_ status: BranchStatus) -> FlowStep {
        let step = { (detail: String, tint: Tint, state: FlowStepState) in
            FlowStep(id: "merge", title: "Merge", detail: detail, systemImage: "arrow.triangle.merge", tint: tint, state: state)
        }
        switch status.request {
        case .unknown, .loading, .failed:
            return step("", .secondary, .unknown)
        case .none:
            return step("not yet", .secondary, .idle)
        case .value(let request):
            switch request.state {
            case .merged: return step("merged", .purple, .done)
            case .opened where isReady(request, checks: status.checks): return step("ready", .green, .current)
            case .opened: return step("not yet", .secondary, .idle)
            default: return step("closed", .secondary, .idle)
            }
        }
    }

    private static func isReady(_ request: BranchStatus.Request, checks: BranchStatus.ChecksState) -> Bool {
        guard request.isDraft == false, request.hasConflicts == false, request.approvals > 0, request.changesRequested == 0 else { return false }
        guard case .value(let value) = checks else { return checks == .none }
        return value.status == .success
    }

    private static func titled(_ step: FlowStep, _ title: String) -> FlowStep {
        var step = step
        step.title = title
        return step
    }
}
