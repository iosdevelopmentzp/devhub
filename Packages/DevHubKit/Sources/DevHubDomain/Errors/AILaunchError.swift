import Foundation

package enum AILaunchError: LocalizedError, Hashable, Sendable {
    case checkout(String)
    case prepare(String)
    case terminal(app: String, message: String)

    package var errorDescription: String? {
        switch self {
        case let .checkout(message): "Could not find the checkout. \(message)"
        case let .prepare(message): "Could not prepare the session. \(message)"
        case let .terminal(app, message): "Could not open \(app). \(message)"
        }
    }
}
