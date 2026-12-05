import Foundation

package enum BranchStatusPolicy {

    package static func request(read: BranchRequestRead?, row: PullRequestSummary?, rowsReadAt: Date?) -> BranchStatus.RequestState {
        if let answer = read?.status, row == nil || isFresh(read?.readAt, rowsReadAt: rowsReadAt) {
            return request(answer: answer, row: row)
        }
        if let row {
            return .value(request(row: row))
        }
        if let failure = read?.failure {
            return .failed(failure)
        }
        return read?.isLoading == true ? .loading : .unknown
    }

    package static func checks(
        requestPipeline: PipelineInfo?,
        branchPipeline: PipelineInfo?,
        circleCI: CIRun?,
        circleCIFailedCount: Int?,
        isComplete: Bool
    ) -> BranchStatus.ChecksState {
        if let requestPipeline {
            return .value(checks(requestPipeline, source: .request))
        }
        if let branchPipeline {
            return .value(checks(branchPipeline, source: .branch))
        }
        if let circleCI {
            return .value(BranchStatus.Checks(status: circleCI.status, failedCount: circleCIFailedCount, webURL: nil, source: .circleCI))
        }
        return isComplete ? .none : .unknown
    }

    package static func requestPipeline(read: BranchRequestRead?, row: PullRequestSummary?) -> PipelineInfo? {
        guard let row else { return nil }
        guard let answered = read?.status?.pullRequest else { return row.pipeline }
        return answered.iid == row.iid ? row.pipeline : nil
    }

    package static func local(of worktree: Worktree) -> BranchStatus.Local {
        BranchStatus.Local(
            head: worktree.head,
            upstream: worktree.upstream,
            isUpstreamGone: worktree.isUpstreamGone,
            ahead: worktree.ahead,
            behind: worktree.behind,
            changedFiles: worktree.isMissing ? nil : worktree.changedFiles,
            aheadOfBase: worktree.aheadOfBase,
            behindBase: worktree.behindBase,
            operation: worktree.operation
        )
    }

    private static func isFresh(_ readAt: Date?, rowsReadAt: Date?) -> Bool {
        guard let rowsReadAt else { return true }
        guard let readAt else { return false }
        return readAt >= rowsReadAt
    }

    private static func request(answer: PullRequestStatus, row: PullRequestSummary?) -> BranchStatus.RequestState {
        guard let info = answer.pullRequest else { return .none }
        let summary = row?.iid == info.iid ? row : nil
        return .value(
            BranchStatus.Request(
                number: info.iid,
                title: info.title,
                state: info.state,
                isDraft: info.isDraft,
                hasConflicts: info.hasConflicts,
                approvals: summary?.approvedBy.count ?? 0,
                changesRequested: summary?.changesRequestedBy.count ?? 0,
                webURL: info.webURL,
                targetBranch: info.targetBranch
            )
        )
    }

    private static func request(row: PullRequestSummary) -> BranchStatus.Request {
        BranchStatus.Request(
            number: row.iid,
            title: row.title,
            state: row.state,
            isDraft: row.isDraft,
            hasConflicts: row.hasConflicts,
            approvals: row.approvedBy.count,
            changesRequested: row.changesRequestedBy.count,
            webURL: row.webURL,
            targetBranch: row.targetBranch
        )
    }

    private static func checks(_ pipeline: PipelineInfo, source: BranchStatus.ChecksSource) -> BranchStatus.Checks {
        BranchStatus.Checks(status: pipeline.status, failedCount: pipeline.failedJobCount, webURL: pipeline.webURL, source: source)
    }
}
