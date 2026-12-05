import Foundation

package enum BuildSourceChoice: Codable, Hashable, Sendable {
    case context
    case main
    case worktree(String)
    case branch(String)

    package var isPinned: Bool {
        self != .context
    }
}
