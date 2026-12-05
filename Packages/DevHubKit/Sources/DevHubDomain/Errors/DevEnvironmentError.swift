import Foundation

package enum DevEnvironmentError: LocalizedError, Equatable, Sendable {
    case homebrewMissing
    case notAllowed(String)
    case command(String)

    package var errorDescription: String? {
        switch self {
        case .homebrewMissing: "Homebrew is not installed."
        case .notAllowed(let command): "DevHub does not run \"\(command)\"."
        case .command(let message): message
        }
    }
}
