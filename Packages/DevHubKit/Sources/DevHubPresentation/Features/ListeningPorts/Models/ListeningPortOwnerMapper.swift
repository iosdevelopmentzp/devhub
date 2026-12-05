import Foundation
import DevHubDomain
import DevHubUI

enum ListeningPortOwnerMapper {
    static func owners(projects: [Project], worktrees: [Worktree]) -> [ListeningPortOwner] {
        let projectOwners = projects
            .filter { $0.path.isEmpty == false }
            .map { ListeningPortOwner(name: $0.name, path: ProjectPath($0.path).expanded, kind: .project) }
        let worktreeOwners = worktrees
            .filter { $0.isMain == false }
            .map { ListeningPortOwner(name: $0.displayName, path: ProjectPath($0.path).expanded, kind: .worktree) }
        return projectOwners + worktreeOwners
    }
}
