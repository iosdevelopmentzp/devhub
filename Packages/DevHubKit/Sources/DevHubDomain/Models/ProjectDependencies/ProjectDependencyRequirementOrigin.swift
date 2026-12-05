import Foundation

package enum ProjectDependencyRequirementOrigin: Hashable, Sendable {
    case xcodeProject
    case packageManifest
}
