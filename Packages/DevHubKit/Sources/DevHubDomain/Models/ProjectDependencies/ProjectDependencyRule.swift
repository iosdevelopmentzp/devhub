import Foundation

package enum ProjectDependencyRule: Hashable, Sendable {
    case upToNextMajor(String)
    case upToNextMinor(String)
    case exact(String)
    case range(String, String)
    case branch(String)
    case revision(String)
    case tag(String)
    case path(String)
    case constraint(String)
    case any
}
