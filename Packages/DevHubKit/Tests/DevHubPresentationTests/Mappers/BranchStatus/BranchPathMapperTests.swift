import Foundation
import Testing
import DevHubDomain
import DevHubUI
@testable import DevHubPresentation

@Suite struct BranchPathMapperTests {
    private struct Row {
        let name: String
        let status: BranchStatus
        let step: String
        let state: FlowStepState
        let detail: String
        let tint: Tint
    }

    private static let clean = BranchStatus.Local(head: "a1b2c3d", upstream: "origin/feature/login", isUpstreamGone: false, ahead: 0, behind: 0, changedFiles: 0)

    private static func status(
        branch: String? = "feature/login",
        local: BranchStatus.Local? = clean,
        request: BranchStatus.RequestState = .none,
        checks: BranchStatus.ChecksState = .none
    ) -> BranchStatus {
        BranchStatus(branch: branch, checkout: nil, local: local, request: request, checks: checks, localReadAt: nil, requestReadAt: nil)
    }

    private static func local(changed: Int? = 0, upstream: String? = "origin/feature/login", gone: Bool = false, ahead: Int = 0, behind: Int = 0, operation: GitOperation? = nil) -> BranchStatus.Local {
        BranchStatus.Local(head: "a1b2c3d", upstream: upstream, isUpstreamGone: gone, ahead: ahead, behind: behind, changedFiles: changed, operation: operation)
    }

    private static func request(state: PullRequestState = .opened, draft: Bool = false, conflicts: Bool = false, approvals: Int = 0, changesRequested: Int = 0) -> BranchStatus.RequestState {
        .value(BranchStatus.Request(number: 21, title: "ABC-5: Login", state: state, isDraft: draft, hasConflicts: conflicts, approvals: approvals, changesRequested: changesRequested, webURL: nil, targetBranch: "main"))
    }

    private static func checks(_ status: CheckStatus, failed: Int? = nil) -> BranchStatus.ChecksState {
        .value(BranchStatus.Checks(status: status, failedCount: failed, webURL: nil, source: .branch))
    }

    private static let table: [Row] = [
        Row(name: "changes not read", status: status(local: nil), step: "changes", state: .unknown, detail: "…", tint: .secondary),
        Row(name: "changes of a missing checkout", status: status(local: local(changed: nil)), step: "changes", state: .unknown, detail: "…", tint: .secondary),
        Row(name: "clean", status: status(), step: "changes", state: .done, detail: "clean", tint: .green),
        Row(name: "changed", status: status(local: local(changed: 3)), step: "changes", state: .current, detail: "3 changed", tint: .blue),
        Row(name: "rebase", status: status(local: local(changed: 1, operation: .rebase)), step: "changes", state: .failed, detail: "rebase", tint: .red),
        Row(name: "push not read", status: status(local: nil), step: "push", state: .unknown, detail: "…", tint: .secondary),
        Row(name: "pushed", status: status(), step: "push", state: .done, detail: "pushed", tint: .green),
        Row(name: "to push", status: status(local: local(ahead: 2)), step: "push", state: .current, detail: "2 to push", tint: .blue),
        Row(name: "behind", status: status(local: local(behind: 3)), step: "push", state: .attention, detail: "3 behind", tint: .orange),
        Row(name: "diverged", status: status(local: local(ahead: 2, behind: 3)), step: "push", state: .attention, detail: "↑2 ↓3", tint: .orange),
        Row(name: "remote gone", status: status(local: local(gone: true)), step: "push", state: .attention, detail: "remote gone", tint: .orange),
        Row(name: "not pushed", status: status(local: local(upstream: nil)), step: "push", state: .idle, detail: "not pushed", tint: .secondary),
        Row(name: "detached", status: status(branch: nil, local: local(upstream: nil)), step: "push", state: .idle, detail: "detached", tint: .secondary),
        Row(name: "request not read", status: status(request: .unknown), step: "request", state: .unknown, detail: "…", tint: .secondary),
        Row(name: "request loading", status: status(request: .loading), step: "request", state: .unknown, detail: "…", tint: .secondary),
        Row(name: "no request", status: status(request: .none), step: "request", state: .idle, detail: "none", tint: .secondary),
        Row(name: "request failed", status: status(request: .failed(.command("offline"))), step: "request", state: .attention, detail: "not read", tint: .orange),
        Row(name: "open", status: status(request: request()), step: "request", state: .current, detail: "#21 open", tint: .blue),
        Row(name: "draft", status: status(request: request(draft: true)), step: "request", state: .current, detail: "#21 draft", tint: .gray),
        Row(name: "conflicts", status: status(request: request(conflicts: true)), step: "request", state: .failed, detail: "#21 conflicts", tint: .red),
        Row(name: "merged", status: status(request: request(state: .merged)), step: "request", state: .done, detail: "#21 merged", tint: .purple),
        Row(name: "closed", status: status(request: request(state: .closed)), step: "request", state: .idle, detail: "#21 closed", tint: .secondary),
        Row(name: "checks not read", status: status(checks: .unknown), step: "checks", state: .unknown, detail: "…", tint: .secondary),
        Row(name: "no checks", status: status(checks: .none), step: "checks", state: .idle, detail: "none", tint: .secondary),
        Row(name: "passed", status: status(checks: checks(.success)), step: "checks", state: .done, detail: "passed", tint: .green),
        Row(name: "failed", status: status(checks: checks(.failed, failed: 2)), step: "checks", state: .failed, detail: "2 failed", tint: .red),
        Row(name: "failed without a count", status: status(checks: checks(.failed)), step: "checks", state: .failed, detail: "failed", tint: .red),
        Row(name: "running", status: status(checks: checks(.running)), step: "checks", state: .current, detail: "running", tint: .blue),
        Row(name: "pending", status: status(checks: checks(.pending)), step: "checks", state: .current, detail: "running", tint: .blue),
        Row(name: "cancelled", status: status(checks: checks(.canceled)), step: "checks", state: .attention, detail: "cancelled", tint: .orange),
        Row(name: "manual", status: status(checks: checks(.manual)), step: "checks", state: .attention, detail: "manual", tint: .orange),
        Row(name: "review not read", status: status(request: .unknown), step: "review", state: .unknown, detail: "…", tint: .secondary),
        Row(name: "no review", status: status(request: .none), step: "review", state: .idle, detail: "not yet", tint: .secondary),
        Row(name: "waiting", status: status(request: request()), step: "review", state: .current, detail: "waiting", tint: .blue),
        Row(name: "approved", status: status(request: request(approvals: 2)), step: "review", state: .done, detail: "2 approved", tint: .green),
        Row(name: "changes requested", status: status(request: request(approvals: 1, changesRequested: 1)), step: "review", state: .attention, detail: "changes requested", tint: .orange),
        Row(name: "reviewed and merged", status: status(request: request(state: .merged)), step: "review", state: .done, detail: "done", tint: .green),
        Row(name: "merge not read", status: status(request: .loading), step: "merge", state: .unknown, detail: "…", tint: .secondary),
        Row(name: "not ready", status: status(request: request(approvals: 1), checks: checks(.running)), step: "merge", state: .idle, detail: "not yet", tint: .secondary),
        Row(name: "ready", status: status(request: request(approvals: 1), checks: checks(.success)), step: "merge", state: .current, detail: "ready", tint: .green),
        Row(name: "ready without checks", status: status(request: request(approvals: 1), checks: .none), step: "merge", state: .current, detail: "ready", tint: .green),
        Row(name: "draft is not ready", status: status(request: request(draft: true, approvals: 1), checks: checks(.success)), step: "merge", state: .idle, detail: "not yet", tint: .secondary),
        Row(name: "merge done", status: status(request: request(state: .merged)), step: "merge", state: .done, detail: "merged", tint: .purple),
    ]

    @Test func everyStateHasOneLookInEveryStyle() {
        for row in Self.table {
            let found = BranchPathStyle.allCases.compactMap { style in
                BranchPathMapper.steps(for: row.status, style: style, words: .gitHub).first { $0.id == row.step }
            }

            #expect(found.isEmpty == false, "\(row.name)")
            for step in found {
                let look = FlowStepLook.look(for: step)
                #expect(step.state == row.state, "\(row.name)")
                #expect(look.detail == row.detail, "\(row.name)")
                #expect(look.tint == row.tint, "\(row.name)")
            }
        }
    }

    @Test func theFullPathHasSixStepsAndTheCompactPathFour() {
        let full = BranchPathMapper.steps(for: .preview, style: .full, words: .gitHub)
        let compact = BranchPathMapper.steps(for: .preview, style: .compact, words: .gitHub)

        #expect(full.map(\.id) == ["changes", "push", "request", "checks", "review", "merge"])
        #expect(full.map(\.title) == ["Changes", "Push", "PR", "Checks", "Review", "Merge"])
        #expect(compact.map(\.id) == ["changes", "push", "request", "checks"])
        #expect(compact.map(\.title) == ["Local", "Remote", "PR", "CI"])
    }

    @Test func marksLeaveOutChecksWhenTheBranchHasNone() {
        let withChecks = BranchPathMapper.steps(for: Self.status(checks: Self.checks(.success)), style: .marks, words: .gitHub)
        let withoutChecks = BranchPathMapper.steps(for: Self.status(checks: .none), style: .marks, words: .gitHub)
        let notRead = BranchPathMapper.steps(for: Self.status(checks: .unknown), style: .marks, words: .gitHub)

        #expect(withChecks.map(\.id) == ["changes", "push", "request", "checks"])
        #expect(withoutChecks.map(\.id) == ["changes", "push", "request"])
        #expect(notRead.map(\.id) == ["changes", "push", "request", "checks"])
    }

    @Test func gitLabWordsNameTheRequestAndThePipeline() {
        let steps = BranchPathMapper.steps(for: Self.status(request: Self.request(), checks: Self.checks(.success)), style: .full, words: .gitLab)

        #expect(steps[2].title == "MR")
        #expect(steps[2].detail == "!21 open")
        #expect(steps[3].title == "Pipeline")
    }

    @Test func aStatusThatIsNotReadIsGreyWithDotsInEveryStyle() {
        for style in BranchPathStyle.allCases {
            let steps = BranchPathMapper.steps(for: .unknown(branch: "feature/login"), style: style, words: .gitHub)

            #expect(steps.isEmpty == false)
            #expect(steps.allSatisfy { $0.state == .unknown && FlowStepLook.look(for: $0).detail == "…" && FlowStepLook.look(for: $0).tint == .secondary })
        }
    }

    @Test func thePreviewStatusIsRead() {
        let steps = BranchPathMapper.steps(for: .preview, style: .full, words: .gitHub)

        #expect(steps.contains { $0.state == .unknown } == false)
        #expect(steps.map(\.detail) == ["3 changed", "2 to push", "#1842 open", "2 failed", "1 approved", "not yet"])
    }

    @Test func styleNamesItsFlowStyle() {
        #expect(BranchPathStyle.allCases.map(\.flowStyle) == [.regular, .compact, .marks])
    }
}
