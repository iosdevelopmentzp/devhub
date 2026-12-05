import Foundation
import DevHubDomain

enum AILaunchRunsInMapper {
    static func runsIn(checkout: AILaunchCheckout, resolvedPath: String?, worktree: Worktree?, mainCheckoutPath: String) -> AILaunchRunsIn {
        guard let path = resolvedPath else {
            let branch = branchName(of: checkout)
            return AILaunchRunsIn(name: branch, icon: "plus.square.on.square", sentence: "a new worktree for \(branch)", createsWorktree: true)
        }
        if let worktree, worktree.kind == .linked {
            let name = worktree.branch ?? (path as NSString).lastPathComponent
            return AILaunchRunsIn(name: name, icon: "square.stack.3d.up", sentence: "the worktree \(name)", createsWorktree: false)
        }
        if worktree?.kind == .main || ProjectPath(path).expanded == ProjectPath(mainCheckoutPath).expanded {
            let name = worktree?.branch ?? (path as NSString).lastPathComponent
            return AILaunchRunsIn(name: name, icon: "house", sentence: "⌂ \(name)", createsWorktree: false)
        }
        let name = path.abbreviatingHome
        return AILaunchRunsIn(name: name, icon: "folder", sentence: name, createsWorktree: false)
    }

    private static func branchName(of checkout: AILaunchCheckout) -> String {
        switch checkout {
        case .branch(let branch): branch
        case .path(let path): (path as NSString).lastPathComponent
        }
    }
}
