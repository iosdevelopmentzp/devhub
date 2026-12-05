import DevHubDomain
import DevHubTestSupport
import DevHubUI
import Foundation
import Testing
@testable import DevHubPresentation

@Suite struct ListeningPortsStoreTests {
    private let harness = StoreHarness()

    private var spy: SpyListeningPortRepository {
        harness.spies.listeningPorts
    }

    private var waits: CallbackRecorder<Duration> {
        harness.listeningPortWaits
    }

    private var activity: ActivityLog {
        harness.activity
    }

    private var store: ListeningPortsStore {
        harness.listeningPorts
    }

    // MARK: Refresh

    @Test func refreshLoadsThePortsAndBuildsTheRows() async {
        spy.listResult = .success([ListeningPortSample.node, ListeningPortSample.vite])

        await store.refresh()

        #expect(store.ports == [ListeningPortSample.node, ListeningPortSample.vite])
        #expect(store.rows.map(\.id) == [ListeningPortSample.node.id, ListeningPortSample.vite.id])
        #expect(store.rows.first?.ownerTag?.text == "App")
        #expect(store.hasLoaded)
        #expect(store.isLoading == false)
        #expect(spy.calls == [.list])
    }

    @Test func aPortInsideAWorktreeShowsTheWorktree() async {
        var port = ListeningPortSample.vite
        port.folder = "\(WorktreeSample.feature.path)/web"
        harness.spies.worktrees.listResult = .success([WorktreeSample.main, WorktreeSample.feature])
        spy.listResult = .success([port])
        await harness.worktrees.refresh()

        await store.refresh()

        #expect(store.rows.first?.ownerTag?.text == WorktreeSample.feature.displayName)
    }

    @Test func aFailedReadShowsTheErrorAndLogsIt() async {
        spy.listResult = .failure(ListeningPortError.command("lsof: boom"))

        await store.refresh()

        #expect(store.failure == ListeningPortError.command("lsof: boom").localizedDescription)
        #expect(store.hasLoaded)
        #expect(activity.events.first?.title == "Cannot read the open ports")
        #expect(activity.events.first?.outcome == .failure)
    }

    @Test func aGoodReadClearsTheError() async {
        spy.listResult = .failure(ListeningPortError.command("boom"))
        await store.refresh()
        spy.listResult = .success([ListeningPortSample.node])

        await store.refresh()

        #expect(store.failure == nil)
        #expect(store.rows.count == 1)
    }

    // MARK: Stop

    @Test func stopSendsTermThenReadsAgainAfterOneSecond() async throws {
        spy.listResults = [
            .success([ListeningPortSample.node]),
            .success([ListeningPortSample.node]),
            .success([]),
            .success([]),
        ]
        await store.refresh()

        store.stop(ListeningPortSample.node.id)

        #expect(store.busyIDs == [ListeningPortSample.node.id])
        #expect(store.rows.first?.isBusy == true)
        try await waitUntil { spy.calls.count == 5 && waits.values.count == 2 && store.busyIDs.isEmpty }
        await settle()
        #expect(spy.calls == [.list, .list, .send(.terminate, pid: 4312), .list, .list])
        #expect(waits.values == [ListeningPortsStore.refreshDelay, ListeningPortsStore.forceStopDelay])
        #expect(store.rows.isEmpty)
        #expect(store.forceStopIDs.isEmpty)
        #expect(activity.events.first?.title == "Stop node (pid 4312)")
    }

    @Test func forceStopShowsWhenTheProcessStillListensAfterThreeSeconds() async throws {
        spy.listResult = .success([ListeningPortSample.node])
        await store.refresh()

        store.stop(ListeningPortSample.node.id)

        try await waitUntil { store.forceStopIDs == [ListeningPortSample.node.id] }
        #expect(store.rows.first?.canForceStop == true)
        #expect(store.busyIDs.isEmpty)
    }

    @Test func forceStopSendsKillAndHidesTheOffer() async throws {
        spy.listResult = .success([ListeningPortSample.node])
        await store.refresh()
        store.stop(ListeningPortSample.node.id)
        try await waitUntil { store.forceStopIDs.isEmpty == false }

        store.forceStop(ListeningPortSample.node.id)

        #expect(store.forceStopIDs.isEmpty)
        try await waitUntil { spy.calls.contains(.send(.kill, pid: 4312)) && store.busyIDs.isEmpty }
        #expect(waits.values.count == 3)
        #expect(activity.events.first?.title == "Force stop node (pid 4312)")
    }

    @Test func dismissHidesTheForceStopOffer() async throws {
        spy.listResult = .success([ListeningPortSample.node])
        await store.refresh()
        store.stop(ListeningPortSample.node.id)
        try await waitUntil { store.forceStopIDs.isEmpty == false }

        store.dismissForceStop(ListeningPortSample.node.id)

        #expect(store.forceStopIDs.isEmpty)
        #expect(store.rows.first?.canForceStop == false)
    }

    @Test func aGoneProcessIsLoggedAsAlreadyStoppedWithoutAForceStopCheck() async throws {
        spy.listResults = [.success([ListeningPortSample.node]), .success([]), .success([])]
        await store.refresh()

        store.stop(ListeningPortSample.node.id)

        try await waitUntil { store.busyIDs.isEmpty && waits.values.count == 1 }
        await settle()
        #expect(spy.calls == [.list, .list, .list])
        #expect(waits.values == [ListeningPortsStore.refreshDelay])
        #expect(activity.events.first?.detail == "node had already stopped")
    }

    @Test func aFailedSignalIsLoggedAndTheRowIsFreeAgain() async throws {
        spy.listResult = .success([ListeningPortSample.node])
        spy.sendError = ListeningPortError.signal("Operation not permitted")
        await store.refresh()

        store.stop(ListeningPortSample.node.id)

        try await waitUntil { store.busyIDs.isEmpty && activity.events.isEmpty == false }
        #expect(activity.events.first?.title == "Stop node (pid 4312) failed")
        #expect(activity.events.first?.outcome == .failure)
        #expect(store.rows.first?.canStop == true)
    }

    @Test func aProtectedProcessIsNeverSignalled() async throws {
        spy.ownProcessID = 4312
        spy.listResult = .success([ListeningPortSample.node])
        await store.refresh()

        store.stop(ListeningPortSample.node.id)

        try await waitUntil { store.busyIDs.isEmpty && activity.events.isEmpty == false }
        #expect(spy.calls == [.list])
        #expect(activity.events.first?.outcome == .failure)
    }

    @Test func anUnknownIDDoesNothing() async {
        store.stop("nothing")

        #expect(store.busyIDs.isEmpty)
        #expect(spy.calls.isEmpty)
    }

    private func settle() async {
        for _ in 0 ..< 100 {
            await Task.yield()
        }
    }
}
