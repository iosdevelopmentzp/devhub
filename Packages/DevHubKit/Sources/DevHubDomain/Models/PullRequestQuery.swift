import Foundation

package struct PullRequestQuery: Hashable, Sendable {
    package var scope: PullRequestScope
    package var state: PullRequestStateFilter
    package var pageSize: Int

    package init(scope: PullRequestScope, state: PullRequestStateFilter, pageSize: Int) {
        self.scope = scope
        self.state = state
        self.pageSize = pageSize
    }
}
