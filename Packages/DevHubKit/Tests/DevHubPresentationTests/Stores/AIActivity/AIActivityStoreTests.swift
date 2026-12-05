import DevHubDomain
import DevHubTestSupport
import Foundation
import Testing
@testable import DevHubPresentation

@Suite struct AIActivityStoreTests {
    private let harness = StoreHarness()

    private var store: AIActivityStore {
        harness.aiActivity
    }

    private var repository: SpyAIActivityRepository {
        harness.spies.aiActivity
    }

    private var changeEvents: Int {
        harness.posted.count { $0.label == "aiActivityChanged" }
    }

    @Test func startReadsTheStreamOnce() async throws {
        store.start()
        store.start()

        #expect(store.isTracking)
        #expect(repository.activitiesCallCount == 1)
    }

    @Test func setTrackingStartsAndStops() async throws {
        store.setTracking(true)
        #expect(store.isTracking)

        store.setTracking(false)

        #expect(store.isTracking == false)
        try await waitUntil { repository.openStreams == 0 }
    }

    @Test func theFirstListIsShownWithoutANotification() async throws {
        store.start()

        repository.emit([AIActivitySample.waiting, AIActivitySample.copilot])

        try await waitUntil { store.activities.count == 2 }
        #expect(store.workingCount == 1)
        #expect(store.waitingCount == 1)
        #expect(store.activity(id: AIActivitySample.copilot.id) == AIActivitySample.copilot)
        #expect(harness.spies.notifications.posted.isEmpty)
        #expect(changeEvents == 1)
    }

    @Test func aSessionThatStartsToWaitIsNotifiedAndLogged() async throws {
        store.start()
        repository.emit([AIActivitySample.working])
        try await waitUntil { store.activities.count == 1 }

        repository.emit([AIActivitySample.waiting])

        try await waitUntil { harness.spies.notifications.posted.count == 1 }
        #expect(harness.spies.notifications.posted == [
            .post(title: "🙋 Claude Code needs your permission", body: "ABC-123 short title · example-app", target: .aiSessions),
        ])
        #expect(harness.activity.events.first?.title == "Claude Code needs your permission")
        #expect(harness.activity.events.first?.outcome == .info)
        #expect(harness.activity.events.first?.kind == .aiSessions)
        #expect(harness.activity.events.first?.target == .aiSessions)
        #expect(store.waitingCount == 1)
        #expect(changeEvents == 2)
    }

    @Test func aLongTurnThatEndsIsNotified() async throws {
        store.start()
        repository.emit([AIActivitySample.working])
        try await waitUntil { store.activities.count == 1 }

        repository.emit([AIActivitySample.finished])

        try await waitUntil { harness.spies.notifications.posted.count == 1 }
        #expect(harness.spies.notifications.posted.first.map(Self.title)?.hasPrefix("✅ Claude Code finished") == true)
    }

    @Test func aMutedKindLogsButPostsNothing() async throws {
        harness.settings.values.setNotifies(.aiSessions, false)
        store.start()
        repository.emit([AIActivitySample.working])
        try await waitUntil { store.activities.count == 1 }

        repository.emit([AIActivitySample.waiting])

        try await waitUntil { harness.activity.events.count == 1 }
        #expect(harness.spies.notifications.posted.isEmpty)
    }

    @Test func noNotificationWhileThePanelIsShown() async throws {
        harness.notifier.panelShown(true)
        store.start()
        repository.emit([AIActivitySample.working])
        try await waitUntil { store.activities.count == 1 }

        repository.emit([AIActivitySample.waiting])

        try await waitUntil { harness.activity.events.count == 1 }
        #expect(harness.spies.notifications.posted.isEmpty)
    }

    @Test func anEqualListChangesNothing() async throws {
        store.start()
        repository.emit([AIActivitySample.waiting])
        try await waitUntil { store.activities.count == 1 }

        repository.emit([AIActivitySample.waiting])
        repository.emit([AIActivitySample.copilot, AIActivitySample.waiting])
        try await waitUntil { store.activities.count == 2 }

        #expect(harness.spies.notifications.posted.isEmpty)
        #expect(changeEvents == 2)
    }

    @Test func aChangeThatKeepsTheCountsPostsNoEvent() async throws {
        store.start()
        repository.emit([AIActivitySample.working])
        try await waitUntil { store.activities.count == 1 }
        var renamed = AIActivitySample.working
        renamed.name = "renamed"

        repository.emit([renamed])
        try await waitUntil { store.activities.first?.name == "renamed" }

        #expect(changeEvents == 1)
    }

    @Test func stopEndsTheStreamAndClearsTheList() async throws {
        store.start()
        repository.emit([AIActivitySample.working])
        try await waitUntil { store.activities.count == 1 }

        store.stop()

        #expect(store.isTracking == false)
        #expect(store.activities.isEmpty)
        #expect(changeEvents == 2)
        try await waitUntil { repository.openStreams == 0 }
    }

    @Test func aStartAfterAStopSendsNothingForTheFirstList() async throws {
        store.start()
        repository.emit([AIActivitySample.working])
        try await waitUntil { store.activities.count == 1 }
        store.stop()

        store.start()
        repository.emit([AIActivitySample.waiting])

        try await waitUntil { store.waitingCount == 1 }
        #expect(harness.spies.notifications.posted.isEmpty)
        #expect(repository.activitiesCallCount == 2)
    }

    private static func title(_ call: SpyUserNotificationRepository.Call) -> String {
        guard case .post(let title, _, _) = call else { return "" }
        return title
    }
}
