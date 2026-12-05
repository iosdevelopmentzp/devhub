import Foundation

package enum AIActivityState: String, CaseIterable, Hashable, Sendable {
    case working
    case needsPermission
    case needsAnswer
    case finished
    case idle
    case unknown

    package var needsUser: Bool {
        self == .needsPermission || self == .needsAnswer
    }

    package var isBusy: Bool {
        self == .working || needsUser
    }
}
