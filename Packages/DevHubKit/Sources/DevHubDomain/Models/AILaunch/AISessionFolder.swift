import Foundation

package struct AISessionFolder: Hashable, Sendable {
    package var path: String
    package var createdAt: Date
    package var bytes: Int64

    package init(path: String, createdAt: Date, bytes: Int64) {
        self.path = path
        self.createdAt = createdAt
        self.bytes = bytes
    }
}
