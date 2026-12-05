import SwiftUI

enum PullRequestDetailsFindShortcut: Equatable {
    case page
    case splitPane

    static func shortcut(isPage: Bool) -> PullRequestDetailsFindShortcut {
        isPage ? .page : .splitPane
    }

    var modifiers: EventModifiers {
        switch self {
        case .page: .command
        case .splitPane: [.command, .option]
        }
    }

    var symbol: String {
        switch self {
        case .page: "⌘F"
        case .splitPane: "⌥⌘F"
        }
    }
}
