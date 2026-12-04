import Foundation

package enum DiskCleanupArea: String, Hashable, Sendable, CaseIterable {
    case xcode
    case simulators
    case packages
}
