import Foundation

package enum ClipboardError: LocalizedError, Hashable, Sendable {
    case writeRefused
    case imageMissing
    case cannotWrite(String)

    package var errorDescription: String? {
        switch self {
        case .writeRefused: "The clipboard did not take the item."
        case .imageMissing: "The image file of this item is gone."
        case let .cannotWrite(name): "Could not write \(name) of the clipboard history."
        }
    }
}
