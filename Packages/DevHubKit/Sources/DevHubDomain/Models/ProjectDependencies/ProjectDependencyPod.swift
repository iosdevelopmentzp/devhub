import Foundation

package struct ProjectDependencyPod: Hashable, Sendable {
    package var name: String
    package var version: String
    package var needs: [ProjectDependencyPodRequirement]

    package init(name: String, version: String, needs: [ProjectDependencyPodRequirement]) {
        self.name = name
        self.version = version
        self.needs = needs
    }
}
