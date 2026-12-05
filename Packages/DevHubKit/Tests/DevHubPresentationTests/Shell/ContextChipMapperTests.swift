import DevHubDomain
import DevHubUI
import Testing
@testable import DevHubPresentation

@Suite struct ContextChipMapperTests {
    private var detached: Worktree {
        var worktree = WorktreeFixture.linked
        worktree.branch = nil
        return worktree
    }

    @Test func theMainCheckoutHasAGreyHouse() {
        let model = chip(WorktreeFixture.main)

        #expect(model.title == "dev")
        #expect(model.icon == "house")
        #expect(model.tint == .secondary)
        #expect(model.operation == nil)
        #expect(model.hint.hasPrefix("dev. Main checkout: /Users/dev/Projects/ExampleApp."))
    }

    @Test func aWorktreeHasAnOrangeStack() {
        let model = chip(WorktreeFixture.linked)

        #expect(model.title == "feature/login")
        #expect(model.icon == WorkContextLabelMapper.worktreeIcon)
        #expect(model.tint == .orange)
        #expect(model.hint.hasPrefix("feature/login. Worktree: /Users/dev/Projects/ExampleApp-login."))
    }

    @Test func aDetachedHeadShowsTheCommit() {
        #expect(chip(detached).title == "detached @ b2c3d4e")
    }

    @Test func anOperationInProgressGetsARedMark() {
        let model = chip(WorktreeFixture.main, operation: .rebase)

        #expect(model.operation == "rebase")
        #expect(model.hint.hasPrefix("Rebase in progress. "))
    }

    @Test func theMenuListsTheCheckoutsWithTheirStatus() {
        var dirty = WorktreeFixture.linked
        dirty.changedFiles = 3
        dirty.ahead = 1

        let menu = ContextChipMapper.menu(projectName: "Example App", worktrees: [WorktreeFixture.main, dirty], activePath: WorktreeFixture.mainPath, canViewBranches: false, canStartAI: true)

        #expect(menu.header == "Checkouts of Example App")
        #expect(menu.checkouts.map(\.title) == ["dev · Main checkout · clean", "feature/login · Worktree · 3 changed · ↑1"])
        #expect(menu.checkouts.map(\.isActive) == [true, false])
        #expect(menu.checkouts.map(\.icon) == ["checkmark", WorkContextLabelMapper.worktreeIcon])
    }

    @Test func aMissingFolderCannotBeMadeActive() {
        var missing = WorktreeFixture.linked
        missing.isMissing = true

        let row = ContextChipMapper.row(for: missing, isActive: false)

        #expect(row.isEnabled == false)
        #expect(row.title == "feature/login · Worktree · folder missing")
    }

    @Test func theMenuRowsKeepTheirOrderAndViewModeWaitsForPhase14() {
        let menu = ContextChipMapper.menu(projectName: "Example App", worktrees: [WorktreeFixture.main], activePath: WorktreeFixture.mainPath, canViewBranches: false, canStartAI: true)

        #expect(menu.branchActions == [.switchBranch, .newWorktree])
        #expect(menu.openActions == [.openInFinder, .openInTerminal, .startAI(.claude), .startAI(.copilot), .openInXcode])
        #expect(menu.branchActions.map(\.title) == ["Switch Branch Here…", "New Worktree…"])
    }

    @Test func theTwoAIRowsStartASessionWithoutAPrompt() {
        let menu = ContextChipMapper.menu(projectName: "Example App", worktrees: [WorktreeFixture.main], activePath: WorktreeFixture.mainPath, canViewBranches: true, canStartAI: true)

        let entries = menu.openActions.compactMap(\.aiEntry)

        #expect(entries == [.launch(.claude, title: "Start Claude Code Here"), .launch(.copilot, title: "Start Copilot CLI Here")])
        #expect(menu.branchActions == [.switchBranch, .viewAnotherBranch, .newWorktree])
    }

    @Test func aDisabledSessionTouchpointHidesTheAIRows() {
        let menu = ContextChipMapper.menu(projectName: "Example App", worktrees: [WorktreeFixture.main], activePath: WorktreeFixture.mainPath, canViewBranches: false, canStartAI: false)

        #expect(menu.openActions == [.openInFinder, .openInTerminal, .openInXcode])
    }

    private func chip(_ worktree: Worktree, operation: GitOperation? = nil) -> ContextChipModel {
        ContextChipMapper.model(label: WorkContextLabelMapper.label(path: worktree.path, worktree: worktree, mainCheckoutPath: WorktreeFixture.mainPath), operation: operation)
    }
}
