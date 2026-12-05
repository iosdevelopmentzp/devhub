import DevHubDomain
import Foundation
import Testing
@testable import DevHubPresentation

@Suite struct ListeningPortOwnerMapperTests {
    @Test func projectsAndLinkedWorktreesBecomeOwners() {
        let owners = ListeningPortOwnerMapper.owners(
            projects: [ProjectFixture.exampleApp],
            worktrees: [WorktreeFixture.main, WorktreeFixture.linked]
        )

        #expect(owners == [
            ListeningPortOwner(name: "ExampleApp", path: "/Users/dev/Projects/ExampleApp", kind: .project),
            ListeningPortOwner(name: "feature/login", path: "/Users/dev/Projects/ExampleApp-login", kind: .worktree),
        ])
    }

    @Test func aProjectPathWithATildeIsExpanded() {
        let project = Project(id: "a", name: "example-app", path: "~/Projects/example-app", scheme: "", bundleID: "")

        let owners = ListeningPortOwnerMapper.owners(projects: [project, .none], worktrees: [])

        #expect(owners.map(\.path) == [NSHomeDirectory() + "/Projects/example-app"])
    }
}
