import Foundation
import DevHubDomain
import DevHubUI

enum ContextChipAction: Hashable, Identifiable {
    case switchBranch
    case viewAnotherBranch
    case newWorktree
    case openInFinder
    case openInTerminal
    case startAI(AIProvider)
    case openInXcode

    var id: String {
        switch self {
        case .switchBranch: "switchBranch"
        case .viewAnotherBranch: "viewAnotherBranch"
        case .newWorktree: "newWorktree"
        case .openInFinder: "openInFinder"
        case .openInTerminal: "openInTerminal"
        case .startAI(let tool): "startAI-" + tool.rawValue
        case .openInXcode: "openInXcode"
        }
    }

    var title: String {
        switch self {
        case .switchBranch: "Switch Branch Here…"
        case .viewAnotherBranch: "View Another Branch…"
        case .newWorktree: "New Worktree…"
        case .openInFinder: "Open in Finder"
        case .openInTerminal: "Open in Terminal"
        case .startAI(let tool): "Start \(AILaunchTouchpointText.toolTitle(tool)) Here"
        case .openInXcode: "Open in Xcode"
        }
    }

    var icon: String {
        switch self {
        case .switchBranch: "arrow.triangle.swap"
        case .viewAnotherBranch: "eye"
        case .newWorktree: "plus.square.on.square"
        case .openInFinder: "folder"
        case .openInTerminal: "terminal"
        case .startAI: "sparkles"
        case .openInXcode: "hammer"
        }
    }

    var aiEntry: AILaunchMenuEntry? {
        guard case .startAI(let tool) = self else { return nil }
        return .launch(tool, title: title)
    }
}
