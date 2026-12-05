import Foundation

package struct ProjectDependencyRequirementFile: Hashable, Sendable {
    package var path: String
    package var origin: ProjectDependencyRequirementOrigin
    package var requirements: [ProjectDependencyRequirement]
    package var isUnderstood: Bool

    package init(path: String, origin: ProjectDependencyRequirementOrigin, requirements: [ProjectDependencyRequirement], isUnderstood: Bool) {
        self.path = path
        self.origin = origin
        self.requirements = requirements
        self.isUnderstood = isUnderstood
    }
}
