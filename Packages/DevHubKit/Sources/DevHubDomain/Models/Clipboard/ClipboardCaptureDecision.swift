import Foundation

package enum ClipboardCaptureDecision: Hashable, Sendable {
    case keep
    case moveToTop(ClipboardItem.ID)
    case skip(ClipboardSkipReason)
}
