import Foundation

package enum ClipboardSkipReason: String, Hashable, Codable, Sendable, CaseIterable {
    case marked
    case ignoredApp
    case secret
    case tooLarge
    case empty
    case unreadable
}
