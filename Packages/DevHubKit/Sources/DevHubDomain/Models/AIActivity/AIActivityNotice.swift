import Foundation

package enum AIActivityNotice: Hashable, Sendable {
    case needsPermission(AIActivity)
    case needsAnswer(AIActivity)
    case finished(AIActivity)
    case more(count: Int)
}
