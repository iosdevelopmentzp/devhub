import Foundation

package enum ClipboardLoadOutcome: Hashable, Sendable {
    case loaded
    case unreadable(String)
}
