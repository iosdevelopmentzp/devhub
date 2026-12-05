import Foundation

package struct WorktreeListing: Hashable, Sendable {
    package var worktrees: [Worktree]
    package var localBranches: [String]

    package init(worktrees: [Worktree], localBranches: [String]) {
        self.worktrees = worktrees
        self.localBranches = localBranches
    }
}
