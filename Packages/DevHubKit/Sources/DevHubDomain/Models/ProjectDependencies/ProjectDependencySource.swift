import Foundation

package enum ProjectDependencySource: Hashable, Sendable {
    case git(String)
    case registry(String)
    case specRepository(String)
    case localPath(String)
}
