import Foundation

package enum ProjectDependencyPodManifestState: Hashable, Sendable {
    case noLockFile
    case notInstalled
    case inSync
    case outOfSync
}
