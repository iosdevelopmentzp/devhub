import Foundation

package struct ProjectDependencyGraph: Hashable, Sendable {
    package var dependencies: [ProjectDependency]
    package var needs: [String: [String]]
    package var linksKnown: Set<ProjectDependencyManager>

    package init(dependencies: [ProjectDependency], needs: [String: [String]], linksKnown: Set<ProjectDependencyManager>) {
        self.dependencies = dependencies
        self.needs = needs
        self.linksKnown = linksKnown
    }

    package static let empty = ProjectDependencyGraph(dependencies: [], needs: [:], linksKnown: [])

    package func dependency(_ id: String) -> ProjectDependency? {
        dependencies.first { $0.id == id }
    }
}
