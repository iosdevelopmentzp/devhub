import Testing
import DevHubDomain
import DevHubUI
import DevHubTestSupport
@testable import DevHubMocks
@testable import DevHubPresentation

@Suite struct AISessionsStoreTests {
    private let harness = StoreHarness()

    private var store: AISessionsStore {
        harness.aiSessions
    }

    @Test func scopeDefaultsToTheProject() {
        #expect(store.scope == .project)
    }

    @Test func scopeIsRestoredFromTheStore() {
        let saved = InMemoryKeyValueStore()
        saved.set("All", forKey: "claude.scope")

        #expect(StoreHarness(store: saved).aiSessions.scope == .all)
    }

    @Test func scopeIsWrittenOnChange() {
        store.scope = .all

        #expect(harness.store.string(forKey: "claude.scope") == "All")
    }

    @Test func refreshLoadsTheSessions() async {
        harness.spies.aiSessions.sessionsResult = AISessionSample.all
        #expect(store.hasLoaded == false)

        await store.refresh()

        #expect(store.sessions == AISessionSample.all)
        #expect(store.hasLoaded)
        #expect(store.isLoading == false)
        #expect(harness.spies.aiSessions.calls == [.sessions])
    }

    @Test func projectScopeKeepsSessionsInsideTheProjectFolder() async {
        harness.spies.aiSessions.sessionsResult = AISessionSample.all
        await store.refresh()

        #expect(store.scoped == [AISessionSample.root, AISessionSample.nested])

        store.scope = .all

        #expect(store.scoped == AISessionSample.all)
    }

    @Test func projectScopeAlsoKeepsSessionsInTheWorktrees() async {
        harness.spies.worktrees.listResult = .success([WorktreeSample.main, WorktreeSample.linked(path: AISessionSample.sibling.cwd, branch: "feature/x")])
        await harness.worktrees.refresh()
        harness.spies.aiSessions.sessionsResult = AISessionSample.all
        await store.refresh()

        #expect(store.scoped == [AISessionSample.root, AISessionSample.nested, AISessionSample.sibling])
    }

    @Test func theProviderFilterIsSavedAndFiltersSessions() async {
        var copilot = AISessionSample.session(id: "copilot", cwd: ProjectSample.path)
        copilot.provider = .copilot
        harness.spies.aiSessions.sessionsResult = [AISessionSample.root, copilot]
        await store.refresh()
        #expect(store.providerFilter == .both)
        #expect(store.scoped.map(\.id) == ["root", "copilot"])

        store.providerFilter = .copilot

        #expect(store.scoped.map(\.id) == ["copilot"])
        #expect(harness.store.string(forKey: "ai.provider") == "copilot")
        let saved = InMemoryKeyValueStore()
        saved.set("claude", forKey: "ai.provider")
        #expect(StoreHarness(store: saved).aiSessions.providerFilter == .claude)
    }

    @Test func aFavoriteIsSavedAndStaysInTheProjectScope() async throws {
        harness.spies.aiSessions.sessionsResult = AISessionSample.all
        await store.refresh()
        let outside = try #require(AISessionSample.all.first { store.scoped.contains($0) == false })

        store.toggleFavorite(outside.id)

        #expect(store.favoriteIDs == [outside.id])
        #expect(store.scoped.contains(outside))
        #expect(harness.store.strings(forKey: "ai.favorites") == [outside.id])
        let saved = InMemoryKeyValueStore()
        saved.set([outside.id], forKey: "ai.favorites")
        #expect(StoreHarness(store: saved).aiSessions.favoriteIDs == [outside.id])
    }

    @Test func aSecondToggleRemovesTheFavorite() {
        store.toggleFavorite("root")
        store.toggleFavorite("root")

        #expect(store.favoriteIDs.isEmpty)
        #expect(harness.store.strings(forKey: "ai.favorites") == [])
    }

    @Test func theLookupGivesBadgesAndTheActiveSection() async throws {
        harness.spies.aiSessions.sessionsResult = [AISessionSample.root, AISessionSample.nested]
        await store.refresh()
        trackActivity()

        harness.spies.aiActivity.emit([AIActivityFixture.activity(id: "nested", state: .needsPermission), AIActivityFixture.activity(id: "root", state: .working)])

        try await waitUntil { store.list.activityText == "1 working · 1 waits" }
        let active = try #require(store.list.sections.first)
        #expect(active.title == "Active")
        #expect(active.rows.map(\.id) == ["nested", "root"])
        #expect(active.rows.map { $0.activityBadge?.tag.text } == ["Needs permission", "Working"])
        #expect(active.rows.allSatisfy { $0.canResume == false })
    }

    @Test func aLiveSessionThatIsNotReadYetIsListed() async throws {
        store.scope = .all
        harness.spies.aiSessions.sessionsResult = [AISessionSample.root]
        await store.refresh()
        trackActivity()

        harness.spies.aiActivity.emit([AIActivityFixture.activity(id: "new", state: .working)])

        try await waitUntil { store.scoped.count == 2 }
        #expect(store.list.sections.first?.rows.map(\.id) == ["new"])
        #expect(store.list.visibleCount == 2)
    }

    @Test func stoppingTheReaderRemovesTheBadges() async throws {
        harness.spies.aiSessions.sessionsResult = [AISessionSample.root]
        await store.refresh()
        trackActivity()
        harness.spies.aiActivity.emit([AIActivityFixture.activity(id: "root", state: .working)])
        try await waitUntil { store.list.activityText != nil }

        harness.aiActivity.setTracking(false)

        #expect(store.list.activityText == nil)
        #expect(store.list.sections.map(\.title).contains("Active") == false)
        #expect(store.list.sections.first?.rows.first?.canResume == true)
    }

    @Test func theListFollowsTheSearch() async {
        harness.spies.aiSessions.sessionsResult = [AISessionSample.root, AISessionSample.nested]
        await store.refresh()
        #expect(store.list.visibleCount == 2)

        harness.session.searchText = "nested"

        #expect(store.list.visibleCount == 1)
        #expect(store.list.scopedCount == 2)
        #expect(store.list.sections.flatMap(\.rows).map(\.id) == ["nested"])
    }

    private func trackActivity() {
        harness.aiActivity.start()
    }
}
