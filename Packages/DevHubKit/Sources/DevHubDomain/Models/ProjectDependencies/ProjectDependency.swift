import Foundation

package struct ProjectDependency: Identifiable, Hashable, Sendable {
    package var id: String {
        Self.id(manager: manager, key: key)
    }

    package var key: String
    package var name: String
    package var manager: ProjectDependencyManager
    package var version: String?
    package var branch: String?
    package var revision: String?
    package var rule: ProjectDependencyRule?
    package var source: ProjectDependencySource?
    package var relation: ProjectDependencyRelation
    package var files: [String]
    package var checkoutPath: String?
    package var newestVersion: String?

    package init(
        key: String,
        name: String,
        manager: ProjectDependencyManager,
        version: String?,
        branch: String?,
        revision: String?,
        rule: ProjectDependencyRule?,
        source: ProjectDependencySource?,
        relation: ProjectDependencyRelation,
        files: [String],
        checkoutPath: String?,
        newestVersion: String?
    ) {
        self.key = key
        self.name = name
        self.manager = manager
        self.version = version
        self.branch = branch
        self.revision = revision
        self.rule = rule
        self.source = source
        self.relation = relation
        self.files = files
        self.checkoutPath = checkoutPath
        self.newestVersion = newestVersion
    }

    package static func id(manager: ProjectDependencyManager, key: String) -> String {
        "\(manager.rawValue):\(key)"
    }
}
