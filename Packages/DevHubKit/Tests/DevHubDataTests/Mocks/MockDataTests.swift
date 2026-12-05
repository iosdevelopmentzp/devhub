import DevHubDomain
import Foundation
import Testing
@testable import DevHubMocks

@Suite struct MockDataTests {
    @Test func staticsAreNotEmpty() {
        #expect(MockData.recentEvents.isEmpty == false)
        #expect(MockData.aiSessions.isEmpty == false)
        #expect(MockData.installedApps.isEmpty == false)
        #expect(MockData.projects.isEmpty == false)
        #expect(MockData.simulatorGroups.flatMap(\.simulators).isEmpty == false)
        #expect(MockData.usage.limits.isEmpty == false)
        #expect(MockData.worktrees.isEmpty == false)
        #expect(MockData.derivedDataSizes.isEmpty == false)
    }

    @Test func worktreesStartWithTheMainCheckout() {
        #expect(MockData.worktrees.first?.kind == .main)
        #expect(MockData.worktrees.dropFirst().allSatisfy { $0.kind != .main })
    }

    @Test func theMainCheckoutTellsOneStory() async throws {
        let main = try #require(MockData.worktrees.first)
        let state = try await MockGitRepository().state(checkoutPath: main.path, mainPath: main.path, settings: .standard)
        let changes = try await MockGitChangesRepository().changes(in: main.path)
        let request = MockData.pullRequests.first { $0.iid == 1842 }

        #expect(state.snapshot.branch == main.branch)
        #expect(state.snapshot.changedFiles == main.changedFiles)
        #expect(Set(changes.map(\.path)).count == main.changedFiles)
        #expect(state.snapshot.aheadOfBase == main.aheadOfBase)
        #expect(state.snapshot.behindBase == main.behindBase)
        #expect(request?.sourceBranch == main.branch)
    }

    @Test func identitiesPointAtMockSimulators() {
        let simulatorIDs = Set(MockData.simulatorGroups.flatMap(\.simulators).map(\.id) + MockData.devices.map(\.id))

        #expect(Set(MockData.installedApps.keys).isSubset(of: simulatorIDs))
    }

    @Test func agoCountsBackFromNow() {
        #expect(MockData.ago(minutes: 1, hours: 1, days: 1) == MockData.now.addingTimeInterval(-(60 + 3_600 + 86_400)))
        #expect(MockData.ago() == MockData.now)
    }
}
