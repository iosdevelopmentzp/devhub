import DevHubDomain
import DevHubUI
import Testing
@testable import DevHubPresentation

@Suite struct ProjectCardMapperTests {
    @Test func withoutACheckoutRead() {
        let model = map(checkout: nil, path: "/Users/dev/Projects/ExampleApp")

        #expect(model.name == "ExampleApp")
        #expect(model.path == "/Users/dev/Projects/ExampleApp")
        #expect(model.worktreeTag == nil)
        #expect(model.branchTag == TagModel("—", tint: .blue, systemImage: "arrow.triangle.branch"))
        #expect(model.statusTags == [TagModel("clean", tint: .green, systemImage: "checkmark")])
    }

    @Test func theMainCheckoutHasNoWorktreeMark() {
        let model = map(checkout: WorktreeFixture.main, path: WorktreeFixture.mainPath)

        #expect(model.path == WorktreeFixture.mainPath)
        #expect(model.worktreeTag == nil)
        #expect(model.branchTag == TagModel("dev", tint: .blue, systemImage: "arrow.triangle.branch"))
        #expect(model.statusTags == [TagModel("clean", tint: .green, systemImage: "checkmark")])
    }

    @Test func anActiveWorktreeShowsItsPathBranchAndAnOrangeMark() {
        let model = map(checkout: WorktreeFixture.linked, path: WorktreeFixture.linked.path)

        #expect(model.path == WorktreeFixture.linked.path)
        #expect(model.branchTag.text == "feature/login")
        #expect(model.worktreeTag?.text == "worktree")
        #expect(model.worktreeTag?.tint == .orange)
        #expect(model.worktreeTag?.systemImage == WorkContextLabelMapper.worktreeIcon)
    }

    @Test func aDirtyCheckoutAheadAndBehind() {
        var main = WorktreeFixture.main
        main.changedFiles = 3
        main.ahead = 2
        main.behind = 1

        let model = map(checkout: main, path: WorktreeFixture.mainPath)

        #expect(model.statusTags == [
            TagModel("3 changed", tint: .orange, systemImage: "pencil"),
            TagModel("↑2"),
            TagModel("↓1", tint: .red)
        ])
    }

    private func map(checkout: Worktree?, path: String) -> ProjectCardModel {
        ProjectCardMapper.model(
            for: ProjectFixture.exampleApp,
            checkout: checkout,
            checkoutPath: path,
            label: WorkContextLabelMapper.label(path: path, worktree: checkout, mainCheckoutPath: WorktreeFixture.mainPath)
        )
    }
}
