import Foundation
import Testing
import DevHubDomain
@testable import DevHubPresentation

@Suite struct AILaunchRunsInMapperTests {
    @Test func theMainCheckoutHasTheHouse() {
        let runsIn = AILaunchRunsInMapper.runsIn(checkout: .path(ProjectSample.path), resolvedPath: ProjectSample.path, worktree: WorktreeSample.main, mainCheckoutPath: ProjectSample.path)

        #expect(runsIn == AILaunchRunsIn(name: "dev", icon: "house", sentence: "⌂ dev", createsWorktree: false))
    }

    @Test func aWorktreeHasTheStack() {
        let runsIn = AILaunchRunsInMapper.runsIn(checkout: .branch("feature/login"), resolvedPath: WorktreeSample.feature.path, worktree: WorktreeSample.feature, mainCheckoutPath: ProjectSample.path)

        #expect(runsIn == AILaunchRunsIn(name: "feature/login", icon: "square.stack.3d.up", sentence: "the worktree feature/login", createsWorktree: false))
    }

    @Test func aBranchWithoutACheckoutCreatesAWorktree() {
        let runsIn = AILaunchRunsInMapper.runsIn(checkout: .branch("feature/new"), resolvedPath: nil, worktree: nil, mainCheckoutPath: ProjectSample.path)

        #expect(runsIn == AILaunchRunsIn(name: "feature/new", icon: "plus.square.on.square", sentence: "a new worktree for feature/new", createsWorktree: true))
    }

    @Test func anUnknownFolderShowsItsPath() {
        let runsIn = AILaunchRunsInMapper.runsIn(checkout: .path("/tmp/other"), resolvedPath: "/tmp/other", worktree: nil, mainCheckoutPath: ProjectSample.path)

        #expect(runsIn.icon == "folder")
        #expect(runsIn.name == "/tmp/other")
    }
}
