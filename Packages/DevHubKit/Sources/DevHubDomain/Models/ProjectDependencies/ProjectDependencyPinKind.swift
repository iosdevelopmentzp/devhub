import Foundation

package enum ProjectDependencyPinKind: Hashable, Sendable {
    case remote
    case local
    case registry
}
