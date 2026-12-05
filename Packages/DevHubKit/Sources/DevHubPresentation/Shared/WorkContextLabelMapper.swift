import Foundation
import DevHubDomain
import DevHubUI

enum WorkContextLabelMapper {
    static let mainIcon = "house"
    static let worktreeIcon = "square.stack.3d.up"

    static func label(path: String, worktree: Worktree?, mainCheckoutPath: String) -> WorkContextLabel {
        if let worktree, worktree.kind == .linked {
            let name = worktree.displayName
            return WorkContextLabel(
                name: name,
                icon: worktreeIcon,
                tint: .orange,
                isWorktree: true,
                target: "worktree \(name)",
                sentence: "worktree \(name)",
                hint: "Worktree: \(ProjectPath(path).abbreviated)"
            )
        }
        if worktree?.kind == .main || path == mainCheckoutPath {
            let name = worktree?.displayName ?? (path as NSString).lastPathComponent
            return WorkContextLabel(
                name: name,
                icon: mainIcon,
                tint: .secondary,
                isWorktree: false,
                target: "main checkout",
                sentence: "⌂ \(name)",
                hint: "Main checkout: \(ProjectPath(path).abbreviated)"
            )
        }
        let name = ProjectPath(path).abbreviated
        return WorkContextLabel(name: name, icon: "folder", tint: .secondary, isWorktree: false, target: name, sentence: name, hint: "Folder: \(name)")
    }

    static func label(of context: WorkContext, worktrees: any WorktreeLookup) -> WorkContextLabel {
        label(path: context.checkoutPath, worktree: context.worktree, mainCheckoutPath: worktrees.mainCheckoutPath)
    }
}
