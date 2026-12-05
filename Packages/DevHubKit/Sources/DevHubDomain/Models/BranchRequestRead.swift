import Foundation

package struct BranchRequestRead: Equatable, Sendable {
    package var status: PullRequestStatus?
    package var failure: PullRequestError?
    package var isLoading: Bool
    package var readAt: Date?

    package init(status: PullRequestStatus?, failure: PullRequestError?, isLoading: Bool, readAt: Date?) {
        self.status = status
        self.failure = failure
        self.isLoading = isLoading
        self.readAt = readAt
    }

    package static let loading = BranchRequestRead(status: nil, failure: nil, isLoading: true, readAt: nil)
}
