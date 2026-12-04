import Foundation

package enum DiskCleanupError: LocalizedError, Sendable {
    case notAllowed(String)
    case command(String)

    package var errorDescription: String? {
        switch self {
        case .notAllowed(let path):
            "DevHub deletes only inside the folders that the Disk tool lists. Not deleted: \(path)"
        case .command(let message):
            message
        }
    }
}
