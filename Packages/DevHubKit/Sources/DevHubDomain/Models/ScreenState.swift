import Foundation

package enum ScreenState: Hashable, Sendable {
    case active
    case displayAsleep
    case locked

    package var allowsReads: Bool {
        self == .active
    }
}
