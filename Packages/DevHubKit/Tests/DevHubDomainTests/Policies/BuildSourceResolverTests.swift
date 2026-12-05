import Testing
@testable import DevHubDomain

@Suite struct BuildSourceResolverTests {
    private let feature = WorktreeFixture.linked(branch: "feature")

    @Test func checkoutPathFindsTheWorktreeOfTheLocalBranch() {
        let path = BuildSourceResolver.checkoutPath(forBranch: "origin/feature", in: [WorktreeFixture.main, feature], remote: "origin")

        #expect(path == feature.path)
    }

    @Test func checkoutPathSkipsAMissingWorktree() {
        var missing = feature
        missing.isMissing = true

        #expect(BuildSourceResolver.checkoutPath(forBranch: "feature", in: [missing], remote: "origin") == nil)
    }

    @Test func checkoutPathIsNilWhenNoWorktreeHasTheBranch() {
        #expect(BuildSourceResolver.checkoutPath(forBranch: "other", in: [WorktreeFixture.main, feature], remote: "origin") == nil)
    }

    @Test func contextUsesTheActiveMainCheckout() {
        let resolution = resolve(.context, worktrees: [WorktreeFixture.main, feature])

        #expect(resolution == .init(path: "/main", worktreeID: nil, label: "App", createsWorktree: false))
    }

    @Test func contextOnTheMainWorktreeNamesItsBranch() {
        let resolution = BuildSourceResolver.resolve(source: .context, worktrees: [WorktreeFixture.main, feature], mainCheckoutPath: WorktreeFixture.mainPath, contextPath: WorktreeFixture.mainPath, projectName: "App", remote: "origin")

        #expect(resolution == .init(path: WorktreeFixture.mainPath, worktreeID: nil, label: "dev", createsWorktree: false))
    }

    @Test func contextUsesTheActiveWorktree() {
        let resolution = resolve(.context, worktrees: [WorktreeFixture.main, feature], context: feature.path)

        #expect(resolution == .init(path: feature.path, worktreeID: feature.path, label: "feature", createsWorktree: false))
    }

    @Test func contextOnAMissingWorktreeBuildsTheMainCheckout() {
        var missing = feature
        missing.isMissing = true

        let resolution = resolve(.context, worktrees: [missing], context: missing.path)

        #expect(resolution == .init(path: "/main", worktreeID: nil, label: "App", createsWorktree: false))
    }

    @Test func contextBeforeTheWorktreeListIsReadUsesTheContextPath() {
        let resolution = resolve(.context, worktrees: [], context: "/worktrees/saved")

        #expect(resolution == .init(path: "/worktrees/saved", worktreeID: nil, label: "saved", createsWorktree: false))
    }

    @Test func mainUsesTheMainCheckoutAndTheMainWorktreeName() {
        let resolution = resolve(.main, worktrees: [WorktreeFixture.main, feature])

        #expect(resolution == .init(path: "/main", worktreeID: nil, label: "dev · main checkout", createsWorktree: false))
    }

    @Test func mainFallsBackToTheProjectNameWithoutAMainWorktree() {
        let resolution = resolve(.main, worktrees: [feature])

        #expect(resolution == .init(path: "/main", worktreeID: nil, label: "App · main checkout", createsWorktree: false))
    }

    @Test func worktreeUsesItsPathWhenAvailable() {
        let resolution = resolve(.worktree(feature.path), worktrees: [WorktreeFixture.main, feature])

        #expect(resolution == .init(path: feature.path, worktreeID: feature.path, label: "feature", createsWorktree: false))
    }

    @Test func missingWorktreeBuildsTheMainCheckoutButKeepsItsID() {
        var missing = feature
        missing.isMissing = true

        let resolution = resolve(.worktree(missing.path), worktrees: [missing])

        #expect(resolution == .init(path: "/main", worktreeID: missing.path, label: "feature", createsWorktree: false))
    }

    @Test func unknownWorktreeIsLabelledWithTheFolderName() {
        let resolution = resolve(.worktree("/somewhere/old-tree"), worktrees: [feature])

        #expect(resolution == .init(path: "/main", worktreeID: "/somewhere/old-tree", label: "old-tree", createsWorktree: false))
    }

    @Test func branchWithALinkedWorktreeUsesThatWorktree() {
        let resolution = resolve(.branch("origin/feature"), worktrees: [WorktreeFixture.main, feature])

        #expect(resolution == .init(path: feature.path, worktreeID: feature.path, label: "origin/feature", createsWorktree: false))
    }

    @Test func branchCheckedOutInTheMainWorktreeHasNoWorktreeID() {
        let resolution = resolve(.branch("dev"), worktrees: [WorktreeFixture.main, feature])

        #expect(resolution == .init(path: WorktreeFixture.mainPath, worktreeID: nil, label: "dev", createsWorktree: false))
    }

    @Test func branchWithoutAWorktreeFallsBackToMainAndSaysANewOneIsCreated() {
        let resolution = resolve(.branch("new"), worktrees: [WorktreeFixture.main, feature])

        #expect(resolution == .init(path: "/main", worktreeID: nil, label: "new · new worktree on run", createsWorktree: true))
    }

    private func resolve(_ source: BuildSourceChoice, worktrees: [Worktree], context: String = "/main") -> BuildSourceResolver.BuildSourceResolution {
        BuildSourceResolver.resolve(source: source, worktrees: worktrees, mainCheckoutPath: "/main", contextPath: context, projectName: "App", remote: "origin")
    }
}
