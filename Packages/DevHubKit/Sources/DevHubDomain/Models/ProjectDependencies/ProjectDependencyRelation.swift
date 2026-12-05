import Foundation

package enum ProjectDependencyRelation: Hashable, Sendable {
    case direct
    case transitive
    case unknown
}
