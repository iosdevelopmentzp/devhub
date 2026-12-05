import Foundation

package struct AIAttachmentPlan: Identifiable, Hashable, Sendable {
    package var attachment: AIAttachment
    package var delivery: AIAttachmentDelivery

    package init(attachment: AIAttachment, delivery: AIAttachmentDelivery) {
        self.attachment = attachment
        self.delivery = delivery
    }

    package var id: String {
        attachment.id
    }
}
