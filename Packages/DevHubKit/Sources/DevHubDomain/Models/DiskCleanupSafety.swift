import Foundation

package enum DiskCleanupSafety: String, Hashable, Sendable, CaseIterable {
    case leftover
    case regenerated
    case review
}
