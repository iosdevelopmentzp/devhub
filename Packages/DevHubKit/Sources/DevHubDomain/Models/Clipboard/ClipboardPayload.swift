import Foundation

package enum ClipboardPayload: Hashable, Sendable {
    case notRead
    case empty
    case text(String)
    case image(Data)

    package var byteCount: Int {
        switch self {
        case .notRead, .empty: 0
        case .text(let text): text.utf8.count
        case .image(let data): data.count
        }
    }
}
