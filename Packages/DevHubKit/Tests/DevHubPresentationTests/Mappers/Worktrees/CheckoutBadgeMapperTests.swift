import Foundation
import Testing
import DevHubDomain
import DevHubUI
@testable import DevHubPresentation

@Suite struct CheckoutBadgeMapperTests {
    private let worktrees = [WorktreeFixture.main, WorktreeFixture.linked]

    private func resolve(_ source: BuildSourceChoice, context: String = WorktreeFixture.mainPath) -> BuildSourceResolver.BuildSourceResolution {
        BuildSourceResolver.resolve(source: source, worktrees: worktrees, mainCheckoutPath: WorktreeFixture.mainPath, contextPath: context, projectName: "ExampleApp", remote: "origin")
    }

    private func badge(_ source: BuildSourceChoice, context: String = WorktreeFixture.mainPath) -> CheckoutBadgeModel {
        CheckoutBadgeMapper.buildSource(source, resolution: resolve(source, context: context), context: resolve(.context, context: context), worktrees: worktrees)
    }

    // MARK: Context

    @Test func theContextOnTheMainCheckoutIsGreyWithAHouse() {
        let model = badge(.context)

        #expect(model.text == "Context · dev")
        #expect(model.icon == "house")
        #expect(model.tint == .secondary)
        #expect(model.isMain)
        #expect(model.isPinned == false)
        #expect(model.useContextHint == nil)
        #expect(model.hint == "Build source: the active checkout, Main checkout · dev. It follows the checkout in the header. Click to pin another checkout.")
    }

    @Test func theContextOnAWorktreeIsGreyWithAStack() {
        let model = badge(.context, context: WorktreeFixture.linked.path)

        #expect(model.text == "Context · feature/login")
        #expect(model.icon == "square.stack.3d.up")
        #expect(model.tint == .secondary)
        #expect(model.isMain == false)
        #expect(model.isPinned == false)
        #expect(model.hint.contains("the active checkout, Worktree · feature/login"))
    }

    // MARK: Pinned

    @Test func aPinnedWorktreeIsOrangeAndOffersTheContext() {
        let model = badge(.worktree(WorktreeFixture.linked.path))

        #expect(model.text == "Pinned: Worktree · feature/login")
        #expect(model.icon == "pin.fill")
        #expect(model.tint == .orange)
        #expect(model.isMain == false)
        #expect(model.isPinned)
        #expect(model.useContextHint == "Remove the pin and build the active checkout, Main checkout · dev")
        #expect(model.hint == "Build source: pinned to Worktree · feature/login. ⌘R builds it, also when the active checkout changes. A branch without a worktree gets one on the next run.")
    }

    @Test func aPinnedMainCheckoutNamesItsBranch() {
        let model = badge(.main, context: WorktreeFixture.linked.path)

        #expect(model.text == "Pinned: Main checkout · dev")
        #expect(model.isMain)
        #expect(model.isPinned)
        #expect(model.useContextHint == "Remove the pin and build the active checkout, Worktree · feature/login")
    }

    @Test func aPinnedMainCheckoutWithoutWorktreesHasNoBranch() {
        let resolution = BuildSourceResolver.resolve(source: .main, worktrees: [], mainCheckoutPath: WorktreeFixture.mainPath, contextPath: WorktreeFixture.mainPath, projectName: "ExampleApp", remote: "origin")

        let model = CheckoutBadgeMapper.buildSource(.main, resolution: resolution, context: resolution, worktrees: [])

        #expect(model.text == "Pinned: Main checkout")
    }

    @Test func aPinnedBranchWithAWorktreeShowsTheWorktree() {
        let model = badge(.branch("feature/login"))

        #expect(model.text == "Pinned: Worktree · feature/login")
        #expect(model.tint == .orange)
    }

    @Test func aPinnedBranchWithoutAWorktreeSaysOneIsCreated() {
        let model = badge(.branch("feature/new"))

        #expect(model.text == "Pinned: Branch · feature/new · new worktree on run")
        #expect(model.tint == .orange)
        #expect(model.isPinned)
    }
}
