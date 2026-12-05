import Foundation

package struct AIAttachment: Identifiable, Hashable, Sendable {
    package var kind: AIAttachmentKind
    package var title: String
    package var fileName: String
    package var content: AIAttachmentContent

    package init(kind: AIAttachmentKind, title: String, fileName: String, content: AIAttachmentContent) {
        self.kind = kind
        self.title = title
        self.fileName = fileName
        self.content = content
    }

    package var id: String {
        kind.rawValue + ":" + fileName
    }
}
