import Foundation

package enum AIAttachmentDelivery: Hashable, Sendable {
    case inPrompt(String)
    case textFile(lines: [String], total: Int)
    case copy(path: String, byteLimit: Int64)
    case link(String)
    case skipped(String)

    package var isSent: Bool {
        if case .skipped = self { return false }
        return true
    }

    package var writesFile: Bool {
        switch self {
        case .textFile, .copy: true
        case .inPrompt, .link, .skipped: false
        }
    }
}
