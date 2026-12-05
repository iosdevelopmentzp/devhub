import Foundation

package struct ClipboardItem: Identifiable, Hashable, Codable, Sendable {
    package let id: String
    package var content: ClipboardContent
    package var contentHash: String
    package var byteCount: Int
    package var sourceApp: ClipboardSourceApp?
    package var copiedAt: Date
    package var pinName: String?

    package init(id: String, content: ClipboardContent, contentHash: String, byteCount: Int, sourceApp: ClipboardSourceApp?, copiedAt: Date, pinName: String?) {
        self.id = id
        self.content = content
        self.contentHash = contentHash
        self.byteCount = byteCount
        self.sourceApp = sourceApp
        self.copiedAt = copiedAt
        self.pinName = pinName
    }

    package var kind: ClipboardKind {
        content.kind
    }

    package var isPinned: Bool {
        pinName != nil
    }

    package var text: String? {
        guard case .text(let text) = content else { return nil }
        return text
    }
}
