import Foundation

package struct DiskVolume: Hashable, Sendable {
    package var name: String?
    package var total: Int64
    package var available: Int64

    package init(name: String?, total: Int64, available: Int64) {
        self.name = name
        self.total = total
        self.available = available
    }

    package var used: Int64 {
        max(total - available, 0)
    }
}
