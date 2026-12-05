import DevHubDomain
import DevHubUI
import Testing
@testable import DevHubPresentation

@Suite struct BuildSourceMenuMapperTests {
    private let worktrees = [WorktreeFixture.main, WorktreeFixture.linked, WorktreeFixture.nested]

    private func resolve(_ source: BuildSourceChoice, worktrees: [Worktree]? = nil, context: String = WorktreeFixture.mainPath) -> BuildSourceResolver.BuildSourceResolution {
        BuildSourceResolver.resolve(source: source, worktrees: worktrees ?? self.worktrees, mainCheckoutPath: WorktreeFixture.mainPath, contextPath: context, projectName: "ExampleApp", remote: "origin")
    }

    private func menu(_ source: BuildSourceChoice, worktrees: [Worktree]? = nil, context: String = WorktreeFixture.mainPath) -> BuildSourceMenuModel {
        let list = worktrees ?? self.worktrees
        return BuildSourceMenuMapper.model(
            source: source,
            resolution: resolve(source, worktrees: list, context: context),
            context: resolve(.context, worktrees: list, context: context),
            worktrees: list,
            mainCheckoutPath: WorktreeFixture.mainPath,
            projectName: "ExampleApp"
        )
    }

    // MARK: Menu

    @Test func theMenuListsTheOtherCheckoutsOnly() {
        var missing = WorktreeFixture.nested
        missing.isMissing = true

        let model = menu(.context, worktrees: [WorktreeFixture.main, WorktreeFixture.linked, missing])

        #expect(model.useContextTitle == "Use Context · Main checkout · dev")
        #expect(model.canUseContext == false)
        #expect(model.pinTitle == "Pin Another Checkout")
        #expect(model.main == nil)
        #expect(model.worktreesTitle == "Worktrees")
        #expect(model.worktrees == [BuildSourceMenuModel.Item(path: WorktreeFixture.linked.path, title: "feature/login", icon: "square.stack.3d.up")])
        #expect(model.otherBranchTitle == "Pin Other Branch…")
        #expect(model.badge.text == "Context · dev")
    }

    @Test func aWorktreeContextOffersTheMainCheckoutAndHidesItself() {
        let model = menu(.context, context: WorktreeFixture.linked.path)

        #expect(model.main == BuildSourceMenuModel.Item(path: WorktreeFixture.mainPath, title: "Main checkout · dev", icon: "house"))
        #expect(model.worktrees.map(\.path) == [WorktreeFixture.nested.path])
    }

    @Test func thePinnedCheckoutHasAPinAndTheContextCanComeBack() {
        let model = menu(.worktree(WorktreeFixture.linked.path))

        #expect(model.canUseContext)
        #expect(model.worktrees.first { $0.path == WorktreeFixture.linked.path }?.icon == "pin.fill")
        #expect(model.worktrees.first { $0.path == WorktreeFixture.nested.path }?.icon == "square.stack.3d.up")
    }

    @Test func aPinnedMainCheckoutHasAPin() {
        let model = menu(.main, context: WorktreeFixture.linked.path)

        #expect(model.main?.icon == "pin.fill")
    }

    @Test func theMainTitleFallsBackToTheProjectName() {
        let model = menu(.context, worktrees: [WorktreeFixture.linked], context: WorktreeFixture.linked.path)

        #expect(model.main?.title == "Main checkout · ExampleApp")
    }

    @Test func itemIDIsThePath() {
        #expect(BuildSourceMenuModel.Item(path: "/tmp/a", title: "a", icon: "house").id == "/tmp/a")
    }

    // MARK: One run

    @Test func aRowRunOfAnotherCheckoutSaysItIsNotTheContext() {
        let oneRun = BuildSourceChoice.worktree(WorktreeFixture.linked.path)

        let built = BuildSourceMenuMapper.oneRunNote(oneRun, resolution: resolve(oneRun), buildSource: resolve(.context), source: .context, isRunning: false, worktrees: worktrees)
        let building = BuildSourceMenuMapper.oneRunNote(oneRun, resolution: resolve(oneRun), buildSource: resolve(.context), source: .context, isRunning: true, worktrees: worktrees)

        #expect(built == BuildSourceNoteModel(
            text: "Built from Worktree · feature/login (not the context)",
            hint: "Build & Run from a row builds that checkout once. ⌘R builds Context · dev again."
        ))
        #expect(building?.text == "Building from Worktree · feature/login (not the context)")
    }

    @Test func aRowRunNextToAPinNamesThePin() {
        let pin = BuildSourceChoice.worktree(WorktreeFixture.nested.path)

        let note = BuildSourceMenuMapper.oneRunNote(.main, resolution: resolve(.main), buildSource: resolve(pin), source: pin, isRunning: false, worktrees: worktrees)

        #expect(note?.text == "Built from Main checkout · dev (not the pinned source)")
        #expect(note?.hint == "Build & Run from a row builds that checkout once. ⌘R builds Pinned: Worktree · \(WorktreeFixture.nested.displayName) again.")
    }

    @Test func aRowRunOfABranchWithoutACheckoutAlwaysHasANote() {
        let oneRun = BuildSourceChoice.branch("feature/new")

        let note = BuildSourceMenuMapper.oneRunNote(oneRun, resolution: resolve(oneRun), buildSource: resolve(.context), source: .context, isRunning: true, worktrees: worktrees)

        #expect(note?.text == "Building from Branch · feature/new · new worktree on run (not the context)")
    }

    @Test func aRowRunOfTheBuildSourceItselfHasNoNote() {
        let oneRun = BuildSourceChoice.main

        #expect(BuildSourceMenuMapper.oneRunNote(oneRun, resolution: resolve(oneRun), buildSource: resolve(.context), source: .context, isRunning: false, worktrees: worktrees) == nil)
        #expect(BuildSourceMenuMapper.oneRunNote(nil, resolution: nil, buildSource: resolve(.context), source: .context, isRunning: false, worktrees: worktrees) == nil)
    }
}
