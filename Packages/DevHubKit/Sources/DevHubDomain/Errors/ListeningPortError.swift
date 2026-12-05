import Foundation

package enum ListeningPortError: LocalizedError, Equatable {
    case command(String)
    case signal(String)
    case protected(String)

    package var errorDescription: String? {
        switch self {
        case .command(let message):
            "Cannot read the open ports: \(message)"
        case .signal(let message):
            "Cannot stop the process: \(message)"
        case .protected(let name):
            "DevHub does not stop \(name): it belongs to macOS or to DevHub."
        }
    }
}
