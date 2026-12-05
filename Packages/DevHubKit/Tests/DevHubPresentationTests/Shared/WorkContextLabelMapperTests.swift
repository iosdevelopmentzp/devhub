import DevHubDomain
import DevHubUI
import Testing
@testable import DevHubPresentation

@Suite struct WorkContextLabelMapperTests {
    @Test func theMainCheckout() {
        let label = WorkContextLabelMapper.label(path: WorktreeFixture.mainPath, worktree: WorktreeFixture.main, mainCheckoutPath: WorktreeFixture.mainPath)

        #expect(label == WorkContextLabel(
            name: "dev",
            icon: "house",
            tint: .secondary,
            isWorktree: false,
            target: "main checkout",
            sentence: "⌂ dev",
            hint: "Main checkout: /Users/dev/Projects/ExampleApp"
        ))
    }

    @Test func aLinkedWorktree() {
        let label = WorkContextLabelMapper.label(path: WorktreeFixture.linked.path, worktree: WorktreeFixture.linked, mainCheckoutPath: WorktreeFixture.mainPath)

        #expect(label.name == "feature/login")
        #expect(label.icon == WorkContextLabelMapper.worktreeIcon)
        #expect(label.tint == .orange)
        #expect(label.isWorktree)
        #expect(label.target == "worktree feature/login")
        #expect(label.sentence == "worktree feature/login")
    }

    @Test func theMainPathBeforeTheListIsRead() {
        let label = WorkContextLabelMapper.label(path: WorktreeFixture.mainPath, worktree: nil, mainCheckoutPath: WorktreeFixture.mainPath)

        #expect(label.name == "ExampleApp")
        #expect(label.target == "main checkout")
    }

    @Test func anotherFolderIsNamedByItsPath() {
        let label = WorkContextLabelMapper.label(path: "/tmp/other", worktree: nil, mainCheckoutPath: WorktreeFixture.mainPath)

        #expect(label.name == "/tmp/other")
        #expect(label.icon == "folder")
        #expect(label.isWorktree == false)
        #expect(label.sentence == "/tmp/other")
    }
}
