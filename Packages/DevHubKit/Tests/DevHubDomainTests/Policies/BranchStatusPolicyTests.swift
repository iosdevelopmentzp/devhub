import Foundation
import Testing
@testable import DevHubDomain

@Suite struct BranchStatusPolicyTests {
    private let earlier = Date(timeIntervalSince1970: 1_800_000_000)
    private let later = Date(timeIntervalSince1970: 1_800_000_060)
    private let branchPipeline = PipelineInfo(status: .running, webURL: URL(string: "https://gitlab.example.com/team/app/-/pipelines/7"), updatedAt: nil, failedJobCount: 0)
    private let requestPipeline = PipelineInfo(status: .failed, webURL: URL(string: "https://gitlab.example.com/team/app/-/pipelines/8"), updatedAt: nil, failedJobCount: 2)

    private func answer(iid: Int?, state: PullRequestState = .opened, readAt: Date? = nil) -> BranchRequestRead {
        let info = iid.map {
            PullRequestInfo(iid: $0, title: "ABC-5: Login", state: state, isDraft: false, webURL: nil, author: "sam", hasConflicts: false, detailedStatus: nil, targetBranch: "dev")
        }
        return BranchRequestRead(status: PullRequestStatus(pullRequest: info, pipeline: branchPipeline), failure: nil, isLoading: false, readAt: readAt ?? earlier)
    }

    private func number(_ state: BranchStatus.RequestState) -> Int? {
        guard case .value(let request) = state else { return nil }
        return request.number
    }

    // MARK: Request

    @Test func aFreshAnswerWinsOverTheListRow() {
        let row = PullRequestSummaryFixture.request(iid: 21, source: "feature/login", state: .opened)

        let state = BranchStatusPolicy.request(read: answer(iid: 30, readAt: later), row: row, rowsReadAt: earlier)

        #expect(number(state) == 30)
    }

    @Test func aFreshAnswerOfNoRequestWinsOverTheRow() {
        let row = PullRequestSummaryFixture.request(iid: 21, source: "feature/login", state: .opened)

        #expect(BranchStatusPolicy.request(read: answer(iid: nil, readAt: later), row: row, rowsReadAt: earlier) == .none)
    }

    @Test func theRowWinsOverAnAnswerReadBeforeIt() {
        let row = PullRequestSummaryFixture.request(iid: 21, source: "feature/login", state: .opened, approvedBy: ["kim"])

        let state = BranchStatusPolicy.request(read: answer(iid: nil, readAt: earlier), row: row, rowsReadAt: later)

        #expect(number(state) == 21)
    }

    @Test func theRowIsUsedWithoutAnAnswer() {
        let row = PullRequestSummaryFixture.request(iid: 21, source: "feature/login", state: .opened, isDraft: true, hasConflicts: true, approvedBy: ["kim", "alex"], changesRequestedBy: ["sam"])

        let state = BranchStatusPolicy.request(read: nil, row: row, rowsReadAt: nil)

        #expect(state == .value(BranchStatus.Request(number: 21, title: "ABC-5: Login", state: .opened, isDraft: true, hasConflicts: true, approvals: 2, changesRequested: 1, webURL: row.webURL, targetBranch: "dev")))
    }

    @Test func anAnswerTakesTheReviewCountsOfTheSameRow() {
        let row = PullRequestSummaryFixture.request(iid: 21, source: "feature/login", state: .opened, approvedBy: ["kim"], changesRequestedBy: ["sam"])

        let state = BranchStatusPolicy.request(read: answer(iid: 21, readAt: later), row: row, rowsReadAt: earlier)

        guard case .value(let request) = state else {
            Issue.record("Expected a request, got \(state)")
            return
        }
        #expect(request.approvals == 1)
        #expect(request.changesRequested == 1)
    }

    @Test func anOlderAnswerStaysWhenTheListHasNoRow() {
        let state = BranchStatusPolicy.request(read: answer(iid: 30, state: .merged, readAt: earlier), row: nil, rowsReadAt: later)

        #expect(number(state) == 30)
    }

    @Test func neitherAnAnswerNorARowIsUnknownNotNone() {
        #expect(BranchStatusPolicy.request(read: nil, row: nil, rowsReadAt: nil) == .unknown)
        #expect(BranchStatusPolicy.request(read: nil, row: nil, rowsReadAt: later) == .unknown)
    }

    @Test func aReadInProgressIsLoading() {
        #expect(BranchStatusPolicy.request(read: .loading, row: nil, rowsReadAt: nil) == .loading)
    }

    @Test func aFailedReadIsFailedNotNone() {
        let read = BranchRequestRead(status: nil, failure: .notLoggedIn(tool: "glab", host: "gitlab.example.com"), isLoading: true, readAt: later)

        #expect(BranchStatusPolicy.request(read: read, row: nil, rowsReadAt: nil) == .failed(.notLoggedIn(tool: "glab", host: "gitlab.example.com")))
    }

    @Test func aFailedReadStillShowsTheRow() {
        let row = PullRequestSummaryFixture.request(iid: 21, source: "feature/login", state: .opened)
        let read = BranchRequestRead(status: nil, failure: .command("offline"), isLoading: false, readAt: later)

        #expect(number(BranchStatusPolicy.request(read: read, row: row, rowsReadAt: earlier)) == 21)
    }

    // MARK: Checks

    @Test func checksComeFromTheRequestThenTheBranchThenCircleCI() {
        let run = CIRun(id: "r", status: .success, branch: "feature/login", revision: nil, subject: nil, createdAt: nil)

        let all = BranchStatusPolicy.checks(requestPipeline: requestPipeline, branchPipeline: branchPipeline, circleCI: run, circleCIFailedCount: 0, isComplete: true)
        let branchAndCircleCI = BranchStatusPolicy.checks(requestPipeline: nil, branchPipeline: branchPipeline, circleCI: run, circleCIFailedCount: 0, isComplete: true)
        let circleCIOnly = BranchStatusPolicy.checks(requestPipeline: nil, branchPipeline: nil, circleCI: run, circleCIFailedCount: 0, isComplete: true)

        #expect(all == .value(BranchStatus.Checks(status: .failed, failedCount: 2, webURL: requestPipeline.webURL, source: .request)))
        #expect(branchAndCircleCI == .value(BranchStatus.Checks(status: .running, failedCount: 0, webURL: branchPipeline.webURL, source: .branch)))
        #expect(circleCIOnly == .value(BranchStatus.Checks(status: .success, failedCount: 0, webURL: nil, source: .circleCI)))
    }

    @Test func noChecksAreNoneOnlyWhenEverySourceWasRead() {
        #expect(BranchStatusPolicy.checks(requestPipeline: nil, branchPipeline: nil, circleCI: nil, circleCIFailedCount: nil, isComplete: true) == .none)
        #expect(BranchStatusPolicy.checks(requestPipeline: nil, branchPipeline: nil, circleCI: nil, circleCIFailedCount: nil, isComplete: false) == .unknown)
    }

    @Test func theRequestPipelineBelongsToTheRowOfTheAnsweredRequest() {
        let row = PullRequestSummaryFixture.request(iid: 21, source: "feature/login", state: .opened, pipeline: requestPipeline)

        #expect(BranchStatusPolicy.requestPipeline(read: nil, row: row) == requestPipeline)
        #expect(BranchStatusPolicy.requestPipeline(read: answer(iid: 21), row: row) == requestPipeline)
        #expect(BranchStatusPolicy.requestPipeline(read: answer(iid: 30), row: row) == nil)
        #expect(BranchStatusPolicy.requestPipeline(read: answer(iid: 21), row: nil) == nil)
    }

    // MARK: Local

    @Test func localFactsComeFromTheWorktreeRow() {
        let worktree = Worktree(
            id: "/repo", path: "/repo", branch: "feature/login", head: "abc1234", kind: .linked, isLocked: false, isMissing: false,
            changedFiles: 3, upstream: "origin/feature/login", isUpstreamGone: false, ahead: 1, behind: 2, isMerged: false,
            lastCommit: "", lastActivity: nil, needsBootstrap: false, aheadOfBase: 4, behindBase: 5, operation: .rebase
        )

        #expect(BranchStatusPolicy.local(of: worktree) == BranchStatus.Local(
            head: "abc1234", upstream: "origin/feature/login", isUpstreamGone: false, ahead: 1, behind: 2,
            changedFiles: 3, aheadOfBase: 4, behindBase: 5, operation: .rebase
        ))
    }

    @Test func aMissingCheckoutHasNoChangedFileCount() {
        var worktree = Worktree(
            id: "/gone", path: "/gone", branch: "feature/gone", head: "", kind: .linked, isLocked: false, isMissing: true,
            changedFiles: 0, upstream: nil, isUpstreamGone: false, ahead: 0, behind: 0, isMerged: false,
            lastCommit: "", lastActivity: nil, needsBootstrap: false
        )
        worktree.isMissing = true

        #expect(BranchStatusPolicy.local(of: worktree).changedFiles == nil)
        #expect(worktree.aheadOfBase == nil)
        #expect(worktree.operation == nil)
    }
}
