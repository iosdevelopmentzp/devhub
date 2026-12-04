import Foundation

package enum DiskCleanupPreset: String, Hashable, Sendable, CaseIterable {
    case recommended
    case safe
    case none
}
