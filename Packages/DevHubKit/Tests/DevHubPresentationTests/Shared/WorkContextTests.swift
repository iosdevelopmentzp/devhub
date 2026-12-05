import Foundation
import Testing
import DevHubDomain
import DevHubTestSupport
@testable import DevHubMocks
@testable import DevHubPresentation

@Suite struct WorkContextTests {
    private let harness = StoreHarness()

    private var context: WorkContext {
        harness.workContext
    }

    private func loadWorktrees(_ worktrees: [Worktree]) async {
        harness.spies.worktrees.listResult = .success(worktrees)
        await harness.worktrees.refresh()
    }

    @Test func theMainCheckoutIsActiveByDefault() async {
        await loadWorktrees([WorktreeSample.main, WorktreeSample.feature])

        #expect(context.isMainCheckout)
        #expect(context.checkoutPath == ProjectSample.path)
        #expect(context.currentBranch == "dev")
    }

    @Test func makeActiveSavesThePathOfTheProjectAndPostsTheEvent() async {
        await loadWorktrees([WorktreeSample.main, WorktreeSample.feature])
        harness.clearPosted()

        context.makeActive(WorktreeSample.feature.path)
        context.makeActive(WorktreeSample.feature.path)

        #expect(context.checkoutPath == WorktreeSample.feature.path)
        #expect(context.currentBranch == "feature/login")
        #expect(harness.store.string(forKey: "context.checkout.app") == WorktreeSample.feature.path)
        #expect(harness.postCount("checkoutChanged") == 1)
    }

    @Test func theMainCheckoutClearsTheSavedPath() async {
        await loadWorktrees([WorktreeSample.main, WorktreeSample.feature])
        context.makeActive(WorktreeSample.feature.path)

        context.makeMainActive()

        #expect(context.isMainCheckout)
        #expect(harness.store.string(forKey: "context.checkout.app") == nil)
        #expect(harness.postCount("checkoutChanged") == 2)
    }

    @Test func aNewContextRestoresTheSavedCheckout() {
        let store = InMemoryKeyValueStore()
        store.set(WorktreeSample.feature.path, forKey: "context.checkout.app")

        let restored = StoreHarness(store: store).workContext

        #expect(restored.checkoutPath == WorktreeSample.feature.path)
        #expect(restored.isMainCheckout == false)
    }

    @Test func eachProjectHasItsOwnCheckout() {
        let harness = StoreHarness(projects: [ProjectSample.app, ProjectSample.other])
        let context = harness.workContext
        context.makeActive(WorktreeSample.feature.path)

        harness.session.selectedProjectID = ProjectSample.other.id
        let other = context.activePath
        harness.session.selectedProjectID = ProjectSample.app.id

        #expect(other == nil)
        #expect(context.activePath == WorktreeSample.feature.path)
    }

    @Test func aRemovedActiveWorktreeReturnsToTheMainCheckout() async {
        await loadWorktrees([WorktreeSample.main, WorktreeSample.feature])
        context.makeActive(WorktreeSample.feature.path)
        harness.clearPosted()

        await loadWorktrees([WorktreeSample.main])

        #expect(context.isMainCheckout)
        #expect(harness.postedLabels.contains("checkoutChanged"))
        #expect(harness.lastActivity?.title == "Back to the main checkout")
        #expect(harness.lastActivity?.detail == "The active worktree App-feature is gone")
    }

    @Test func aMissingFolderAlsoReturnsToTheMainCheckout() async {
        await loadWorktrees([WorktreeSample.main, WorktreeSample.missing])
        context.makeActive(WorktreeSample.missing.path)

        harness.events.post(.worktreesChanged)

        #expect(context.isMainCheckout)
    }

    @Test func anUnreadListKeepsTheSavedCheckout() async {
        context.makeActive(WorktreeSample.feature.path)

        harness.events.post(.worktreesChanged)

        #expect(context.checkoutPath == WorktreeSample.feature.path)
    }

    @Test func theCleanStateComesFromTheWorktreeList() async {
        var dirty = WorktreeSample.feature
        dirty.changedFiles = 3
        await loadWorktrees([WorktreeSample.main, dirty])

        #expect(context.isClean == true)
        context.makeActive(dirty.path)
        #expect(context.isClean == false)
        #expect(context.currentUpstream == "origin/feature/login")
    }

    @Test func theBranchIsKnownBeforeTheGitTabIsRead() async {
        await loadWorktrees([WorktreeSample.main, WorktreeSample.feature])

        context.makeActive(WorktreeSample.feature.path)

        #expect(harness.git.state == nil)
        #expect(context.currentBranch == "feature/login")
        #expect(context.baseName == "main")
    }
}
