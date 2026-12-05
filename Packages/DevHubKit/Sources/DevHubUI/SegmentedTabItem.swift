import Foundation

package struct SegmentedTabItem<ID: Hashable>: Identifiable {
    package let id: ID
    package let title: String
    package let systemImage: String?
    package let badge: String?

    package init(id: ID, title: String, systemImage: String? = nil, badge: String? = nil) {
        self.id = id
        self.title = title
        self.systemImage = systemImage
        self.badge = badge
    }
}
