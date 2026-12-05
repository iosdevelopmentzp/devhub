import Foundation

package struct BranchStatus: Equatable, Sendable {
    package struct Checkout: Hashable, Sendable {
        package var path: String
        package var kind: Worktree.Kind

        package init(path: String, kind: Worktree.Kind) {
            self.path = path
            self.kind = kind
        }
    }

    package struct Local: Hashable, Sendable {
        package var head: String
        package var upstream: String?
        package var isUpstreamGone: Bool
        package var ahead: Int
        package var behind: Int
        package var changedFiles: Int?
        package var aheadOfBase: Int?
        package var behindBase: Int?
        package var operation: GitOperation?

        package init(
            head: String,
            upstream: String?,
            isUpstreamGone: Bool,
            ahead: Int,
            behind: Int,
            changedFiles: Int?,
            aheadOfBase: Int? = nil,
            behindBase: Int? = nil,
            operation: GitOperation? = nil
        ) {
            self.head = head
            self.upstream = upstream
            self.isUpstreamGone = isUpstreamGone
            self.ahead = ahead
            self.behind = behind
            self.changedFiles = changedFiles
            self.aheadOfBase = aheadOfBase
            self.behindBase = behindBase
            self.operation = operation
        }
    }

    package struct Request: Hashable, Sendable {
        package var number: Int
        package var title: String
        package var state: PullRequestState
        package var isDraft: Bool
        package var hasConflicts: Bool
        package var approvals: Int
        package var changesRequested: Int
        package var webURL: URL?
        package var targetBranch: String

        package init(
            number: Int,
            title: String,
            state: PullRequestState,
            isDraft: Bool,
            hasConflicts: Bool,
            approvals: Int,
            changesRequested: Int,
            webURL: URL?,
            targetBranch: String
        ) {
            self.number = number
            self.title = title
            self.state = state
            self.isDraft = isDraft
            self.hasConflicts = hasConflicts
            self.approvals = approvals
            self.changesRequested = changesRequested
            self.webURL = webURL
            self.targetBranch = targetBranch
        }
    }

    package enum RequestState: Equatable, Sendable {
        case unknown
        case loading
        case none
        case value(Request)
        case failed(PullRequestError)
    }

    package enum ChecksSource: Hashable, Sendable {
        case request
        case branch
        case circleCI
    }

    package struct Checks: Hashable, Sendable {
        package var status: CheckStatus
        package var failedCount: Int?
        package var webURL: URL?
        package var source: ChecksSource

        package init(status: CheckStatus, failedCount: Int?, webURL: URL?, source: ChecksSource) {
            self.status = status
            self.failedCount = failedCount
            self.webURL = webURL
            self.source = source
        }
    }

    package enum ChecksState: Hashable, Sendable {
        case unknown
        case none
        case value(Checks)
    }

    package var branch: String?
    package var checkout: Checkout?
    package var local: Local?
    package var request: RequestState
    package var checks: ChecksState
    package var localReadAt: Date?
    package var requestReadAt: Date?

    package init(
        branch: String?,
        checkout: Checkout?,
        local: Local?,
        request: RequestState,
        checks: ChecksState,
        localReadAt: Date?,
        requestReadAt: Date?
    ) {
        self.branch = branch
        self.checkout = checkout
        self.local = local
        self.request = request
        self.checks = checks
        self.localReadAt = localReadAt
        self.requestReadAt = requestReadAt
    }

    package static func unknown(branch: String?) -> BranchStatus {
        BranchStatus(branch: branch, checkout: nil, local: nil, request: .unknown, checks: .unknown, localReadAt: nil, requestReadAt: nil)
    }
}
