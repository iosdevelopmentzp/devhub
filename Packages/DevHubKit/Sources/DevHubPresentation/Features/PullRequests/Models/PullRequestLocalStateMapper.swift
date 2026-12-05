import Foundation
import DevHubDomain
import DevHubUI

enum PullRequestLocalStateMapper {

    static func state(for branch: String, activePath: String, activeBranch: String?, localBranches: Set<String>, checkoutPath: String?, mainCheckoutPath: String) -> PullRequestLocalState {
        if branch == activeBranch || (checkoutPath != nil && checkoutPath == activePath) {
            return .active(path: activePath, isMain: activePath == mainCheckoutPath)
        }
        if let checkoutPath {
            return checkoutPath == mainCheckoutPath ? .mainCheckout(path: checkoutPath) : .worktree(path: checkoutPath)
        }
        return localBranches.contains(branch) ? .local : .none
    }

    static func state(for branch: String, context: any CheckoutContext, worktrees: any WorktreeLookup) -> PullRequestLocalState {
        state(
            for: branch,
            activePath: context.checkoutPath,
            activeBranch: context.currentBranch,
            localBranches: Set(worktrees.localBranches),
            checkoutPath: worktrees.checkoutPath(forBranch: branch),
            mainCheckoutPath: worktrees.mainCheckoutPath
        )
    }

    static func tag(for state: PullRequestLocalState) -> TagModel? {
        switch state {
        case .active(let path, let isMain):
            TagModel("active", tint: .blue, systemImage: "scope", hint: isMain ? "The source branch is in the active checkout: the main checkout" : "The source branch is in the active checkout: the worktree \(ProjectPath(path).abbreviated)")
        case .mainCheckout:
            TagModel("main checkout", tint: .teal, systemImage: "house", hint: "The source branch is checked out in the main checkout. Make Active in the menu works there.")
        case .worktree(let path):
            TagModel("worktree", tint: .teal, systemImage: "folder", hint: "The source branch has a worktree: \(ProjectPath(path).abbreviated)")
        case .local:
            TagModel("local", tint: .teal, systemImage: "laptopcomputer", hint: "The source branch exists on this Mac")
        case .none:
            nil
        }
    }

    static func checkoutPath(of state: PullRequestLocalState) -> String? {
        switch state {
        case .mainCheckout(let path), .worktree(let path): path
        case .active, .local, .none: nil
        }
    }
}
