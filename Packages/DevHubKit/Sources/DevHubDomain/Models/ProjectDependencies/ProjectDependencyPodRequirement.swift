import Foundation

package struct ProjectDependencyPodRequirement: Hashable, Sendable {
    package var name: String
    package var constraint: String?

    package init(name: String, constraint: String?) {
        self.name = name
        self.constraint = constraint
    }

    package var rootName: String {
        String(name.split(separator: "/", maxSplits: 1).first ?? Substring(name))
    }
}
