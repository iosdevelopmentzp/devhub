import Foundation

package struct AIAttachmentWritten: Identifiable, Hashable, Sendable {
    package var plan: AIAttachmentPlan
    package var path: String?
    package var bytes: Int64?

    package init(plan: AIAttachmentPlan, path: String?, bytes: Int64?) {
        self.plan = plan
        self.path = path
        self.bytes = bytes
    }

    package var id: String {
        plan.id
    }
}
