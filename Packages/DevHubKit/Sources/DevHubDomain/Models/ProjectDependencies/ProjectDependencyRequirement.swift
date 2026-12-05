import Foundation

package struct ProjectDependencyRequirement: Hashable, Sendable {
    package var location: String
    package var kind: ProjectDependencyPinKind
    package var rule: ProjectDependencyRule

    package init(location: String, kind: ProjectDependencyPinKind, rule: ProjectDependencyRule) {
        self.location = location
        self.kind = kind
        self.rule = rule
    }
}
