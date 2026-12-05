import Foundation
import DevHubDomain
import DevHubUI

enum PullRequestStatusMapper {
    static let computingStates: Set<String> = ["checking", "unchecked", "preparing", "approvals_syncing"]

    static func column(for request: PullRequestSummary, context: PullRequestRowContext) -> PullRequestStatusColumnModel {
        let date = activityDate(of: request)
        return PullRequestStatusColumnModel(
            checks: checks(for: request, context: context),
            review: review(for: request, context: context),
            conversation: conversation(for: request),
            ageText: date.map { ageText(seconds: context.now.timeIntervalSince($0)) },
            ageHint: ageHint(for: request)
        )
    }

    static func checks(for request: PullRequestSummary, context: PullRequestRowContext) -> PullRequestStatusCell<PullRequestStatusRing> {
        let words = context.words
        guard let pipeline = request.pipeline else {
            if request.state == .opened, expectsChecks(request.detailedStatus) {
                return .loading(hint: "\(words.hostTitle) has not sent the \(words.checks) of this \(words.request) yet")
            }
            return .loaded(PullRequestStatusRing(fraction: 0, tint: .secondary, systemImage: "minus", isLive: false, hint: "No \(words.checks) on the last commit"))
        }
        let progress = passedJobs(of: context.details[request.iid]?.jobs ?? [], words: words)
        let onHold = request.state == .opened ? context.onHoldJobs[request.iid] ?? [] : []
        if onHold.isEmpty == false || pipeline.status == .manual {
            let jobs = onHold.isEmpty ? "" : ": \(onHold.joined(separator: ", "))"
            return .loaded(PullRequestStatusRing(fraction: progress?.fraction ?? 1, tint: .orange, systemImage: "pause.fill", isLive: false, hint: hint(progress, "\(words.checksTitle) on hold\(jobs). Approve the job in the \(words.checks) of this \(words.request). Click to open it.")))
        }
        let tagHint = PullRequestTagMapper.compactPipelineTag(pipeline, words: words).hint ?? ""
        switch pipeline.status {
        case .success:
            return .loaded(PullRequestStatusRing(fraction: 1, tint: .green, systemImage: "checkmark", isLive: false, hint: hint(progress, tagHint)))
        case .failed:
            return .loaded(PullRequestStatusRing(fraction: progress?.fraction ?? 1, tint: .red, systemImage: "xmark", isLive: false, hint: hint(progress, tagHint)))
        case .running:
            return .loaded(PullRequestStatusRing(fraction: progress?.fraction ?? 0, tint: .blue, systemImage: "arrow.triangle.2.circlepath", isLive: true, hint: hint(progress, tagHint)))
        case .pending, .created, .waitingForResource, .preparing, .scheduled:
            return .loaded(PullRequestStatusRing(fraction: progress?.fraction ?? 0, tint: .blue, systemImage: "clock", isLive: false, hint: hint(progress, tagHint)))
        case .canceled:
            return .loaded(PullRequestStatusRing(fraction: progress?.fraction ?? 1, tint: .secondary, systemImage: "xmark", isLive: false, hint: hint(progress, tagHint)))
        case .skipped:
            return .loaded(PullRequestStatusRing(fraction: 1, tint: .secondary, systemImage: "forward.fill", isLive: false, hint: tagHint))
        case .manual:
            return .loaded(PullRequestStatusRing(fraction: progress?.fraction ?? 1, tint: .orange, systemImage: "pause.fill", isLive: false, hint: tagHint))
        case .other(let name):
            return .failed(reason: "\(words.hostTitle) sent the \(words.checks) state “\(name)”, which DevHub cannot read")
        }
    }

    static func review(for request: PullRequestSummary, context: PullRequestRowContext) -> PullRequestStatusCell<PullRequestStatusMark> {
        let words = context.words
        if request.changesRequestedBy.isEmpty == false {
            return .loaded(PullRequestStatusMark(systemImage: "exclamationmark.bubble.fill", tint: .orange, hint: "Changes requested by \(names(request.changesRequestedBy, username: context.username))"))
        }
        if let approval = PullRequestTagMapper.approvalTag(approvedBy: request.approvedBy, username: context.username) {
            return .loaded(PullRequestStatusMark(systemImage: "checkmark.seal.fill", tint: .green, hint: approval.hint ?? approval.text))
        }
        guard request.state == .opened else {
            return .loaded(PullRequestStatusMark(systemImage: "seal", tint: .secondary, hint: "Nobody approved it"))
        }
        if request.isDraft {
            return .loaded(PullRequestStatusMark(systemImage: "seal", tint: .secondary, hint: "Draft: not ready for review"))
        }
        if let reviewer = context.reviewer, ReviewQueuePolicy.needsMyReview(request, reviewer: reviewer) {
            return .loaded(PullRequestStatusMark(systemImage: "eye.fill", tint: .indigo, hint: "Needs your review. \(PullRequestRowMapper.reviewHint(request, rule: reviewer.rule))"))
        }
        if isComputing(request.detailedStatus) {
            return .loading(hint: "\(words.hostTitle) is still checking this \(words.request)")
        }
        let waiting = waitingText(request)
        if request.detailedStatus == .notApproved {
            return .loaded(PullRequestStatusMark(systemImage: "eye", tint: .secondary, hint: "Needs approval\(waiting)"))
        }
        return .loaded(PullRequestStatusMark(systemImage: "seal", tint: .secondary, hint: "No review yet\(waiting)"))
    }

    static func conversation(for request: PullRequestSummary) -> PullRequestStatusCell<PullRequestStatusConversation> {
        let open = request.state == .opened ? request.openThreadCount : 0
        var parts = [request.commentCount == 0 ? "No comments" : CountText.count(request.commentCount, "comment")]
        if request.threadCount > 0 {
            parts.append(open > 0 ? "\(open) of \(CountText.count(request.threadCount, "thread")) open" : "\(CountText.count(request.threadCount, "thread")) resolved")
        }
        return .loaded(PullRequestStatusConversation(
            commentCount: request.commentCount,
            openThreadCount: open,
            openText: open > 0 ? "\(open) open" : nil,
            hint: parts.joined(separator: ", ")
        ))
    }

    static func ageText(seconds: TimeInterval) -> String {
        let minute: TimeInterval = 60
        let hour = minute * 60
        let day = hour * 24
        switch max(seconds, 0) {
        case ..<minute: return "now"
        case ..<hour: return "\(Int(seconds / minute))m"
        case ..<day: return "\(Int(seconds / hour))h"
        case ..<(day * 7): return "\(Int(seconds / day))d"
        case ..<(day * 30): return "\(Int(seconds / (day * 7)))w"
        case ..<(day * 365): return "\(Int(seconds / (day * 30)))mo"
        default: return "\(Int(seconds / (day * 365)))y"
        }
    }

    static func passedJobs(of jobs: [PipelineJob], words: CodeHostWords) -> (fraction: Double, text: String)? {
        guard jobs.isEmpty == false else { return nil }
        let passed = jobs.filter { $0.status == .success || $0.status == .skipped }.count
        return (Double(passed) / Double(jobs.count), "\(passed) of \(CountText.count(jobs.count, words.job)) passed")
    }

    static func expectsChecks(_ detail: MergeReadiness?) -> Bool {
        detail == .ciStillRunning || detail == .ciMustPass || isComputing(detail)
    }

    static func isComputing(_ detail: MergeReadiness?) -> Bool {
        guard case .other(let name)? = detail else { return false }
        return computingStates.contains(name)
    }

    private static func hint(_ progress: (fraction: Double, text: String)?, _ text: String) -> String {
        guard let progress else { return text }
        return "\(progress.text). \(text)"
    }

    private static func names(_ names: [String], username: String?) -> String {
        names.map { $0 == username ? "you" : $0 }.joined(separator: ", ")
    }

    private static func waitingText(_ request: PullRequestSummary) -> String {
        let people = request.reviewers + request.requestedTeams
        return people.isEmpty ? "" : ". Waiting for \(people.joined(separator: ", "))"
    }

    private static func activityDate(of request: PullRequestSummary) -> Date? {
        switch request.state {
        case .merged: request.mergedAt ?? request.updatedAt
        case .closed: request.closedAt ?? request.updatedAt
        default: request.updatedAt
        }
    }

    private static func ageHint(for request: PullRequestSummary) -> String? {
        let parts = [PullRequestRowMapper.dateText(request), request.createdAt.map { "opened \($0.relativeDescription)" }].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: ", ")
    }
}
