import Foundation

package enum ClipboardContent: Hashable, Codable, Sendable {
    case text(String)
    case image(ClipboardImageInfo)

    package var kind: ClipboardKind {
        switch self {
        case .text: .text
        case .image: .image
        }
    }
}
