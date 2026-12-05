import Foundation

package enum AILaunchCheckout: Hashable, Sendable {
    case path(String)
    case branch(String)
}
