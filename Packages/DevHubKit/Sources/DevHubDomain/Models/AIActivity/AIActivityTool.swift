import Foundation

package struct AIActivityTool: Hashable, Sendable {
    package let id: String
    package var name: String
    package var startedAt: Date

    package init(id: String, name: String, startedAt: Date) {
        self.id = id
        self.name = name
        self.startedAt = startedAt
    }
}
