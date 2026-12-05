import Foundation

package struct ProjectDependencyPin: Hashable, Sendable {
    package var identity: String
    package var name: String?
    package var location: String
    package var kind: ProjectDependencyPinKind
    package var version: String?
    package var branch: String?
    package var revision: String?

    package init(identity: String, name: String?, location: String, kind: ProjectDependencyPinKind, version: String?, branch: String?, revision: String?) {
        self.identity = identity
        self.name = name
        self.location = location
        self.kind = kind
        self.version = version
        self.branch = branch
        self.revision = revision
    }
}
