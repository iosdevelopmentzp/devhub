import Foundation

package enum ActivityTarget: Hashable, Codable, Sendable {
    case pullRequest(iid: Int)
    case reviewQueue
    case worktree(path: String)
    case build
    case inbox
    case utilities
    case git
    case aiSessions
}
