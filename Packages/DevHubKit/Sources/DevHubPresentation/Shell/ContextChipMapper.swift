import Foundation
import DevHubDomain
import DevHubUI

enum ContextChipMapper {
    static func model(label: WorkContextLabel, operation: GitOperation?) -> ContextChipModel {
        var hint = "\(label.name). \(label.hint). Home, Git, scripts and the palette work here. Click to choose another checkout."
        if let operation {
            hint = "\(operation.name.capitalized) in progress. " + hint
        }
        return ContextChipModel(
            title: label.name,
            icon: label.icon,
            tint: label.tint,
            operation: operation?.name,
            hint: hint
        )
    }

    static func menu(projectName: String, worktrees: [Worktree], activePath: String, canViewBranches: Bool, canStartAI: Bool) -> ContextChipMenuModel {
        var branchActions: [ContextChipAction] = [.switchBranch]
        if canViewBranches {
            branchActions.append(.viewAnotherBranch)
        }
        branchActions.append(.newWorktree)
        var openActions: [ContextChipAction] = [.openInFinder, .openInTerminal]
        if canStartAI {
            openActions += AIProvider.allCases.sorted { $0 == .claude && $1 != .claude }.map(ContextChipAction.startAI)
        }
        openActions.append(.openInXcode)
        return ContextChipMenuModel(
            header: "Checkouts of \(projectName)",
            checkouts: worktrees.map { row(for: $0, isActive: $0.path == activePath) },
            branchActions: branchActions,
            openActions: openActions
        )
    }

    static func row(for worktree: Worktree, isActive: Bool) -> ContextChipCheckoutRow {
        let kind = worktree.isMain ? "Main checkout" : "Worktree"
        return ContextChipCheckoutRow(
            id: worktree.id,
            title: [worktree.displayName, kind, status(of: worktree)].joined(separator: " · "),
            icon: isActive ? "checkmark" : (worktree.isMain ? WorkContextLabelMapper.mainIcon : WorkContextLabelMapper.worktreeIcon),
            isActive: isActive,
            isEnabled: worktree.isMissing == false
        )
    }

    static func status(of worktree: Worktree) -> String {
        guard worktree.isMissing == false else { return "folder missing" }
        var parts = [worktree.changedFiles == 0 ? "clean" : "\(worktree.changedFiles) changed"]
        if let operation = worktree.operation {
            parts.append(operation.name)
        }
        if worktree.ahead > 0 || worktree.behind > 0 {
            parts.append(SyncText.text(ahead: worktree.ahead, behind: worktree.behind))
        }
        return parts.joined(separator: " · ")
    }
}
