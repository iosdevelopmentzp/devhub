import Foundation

package struct ClipboardHistory: Hashable, Sendable {
    package let items: [ClipboardItem]
    package let skipped: [ClipboardSkipReason: Int]
    package let failure: String?

    package init(items: [ClipboardItem], skipped: [ClipboardSkipReason: Int], failure: String?) {
        self.items = items
        self.skipped = skipped
        self.failure = failure
    }

    package static let empty = ClipboardHistory(items: [], skipped: [:], failure: nil)
}
