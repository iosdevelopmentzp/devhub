import Foundation
import Testing
import DevHubDomain
import DevHubTestSupport
@testable import DevHubMocks
@testable import DevHubPresentation

@Suite struct UsageAlertStoreTests {
    private let saved = InMemoryKeyValueStore()
    private let harness: StoreHarness

    init() {
        harness = StoreHarness(store: saved)
    }

    private var store: UsageAlertStore {
        harness.usageAlerts
    }

    private var posted: [SpyUserNotificationRepository.Call] {
        harness.spies.notifications.posted
    }

    private func claude(_ percent: Double, resetsAt: Date? = .now.addingTimeInterval(7_200)) -> ClaudeUsage {
        ClaudeUsage(plan: "Max", limits: [UsageLimit(id: "five_hour", title: "Session", usedFraction: percent / 100, resetsAt: resetsAt)], updatedAt: .now)
    }

    private func copilot(_ percent: Double) -> CopilotUsage {
        CopilotUsage(plan: "Pro", limits: [UsageLimit(id: "premium", title: "Premium", usedFraction: percent / 100, resetsAt: nil)], updatedAt: .now)
    }

    @Test func aStepIsNotifiedLoggedAndSaved() async throws {
        store.check(claude: claude(85), copilot: nil)

        try await waitUntil { posted.count == 1 }
        #expect(posted.first.map(Self.title) == "⏳ Claude session limit: 85% used")
        #expect(posted.first.map(Self.target) == .aiSessions)
        #expect(harness.activity.events.first?.title == "Claude session limit: 85% used")
        #expect(harness.activity.events.first?.outcome == .info)
        #expect(harness.activity.events.first?.kind == .usageLimits)
        #expect(harness.activity.events.first?.target == .aiSessions)
        #expect(saved.decode(UsageAlertState.self, forKey: UsageAlertStore.stateKey)?.window(provider: .claude, limitID: "five_hour")?.sentStep == 80)
    }

    @Test func theSameValueTwiceGivesOneNotice() async {
        store.check(claude: claude(85), copilot: nil)
        store.check(claude: claude(86), copilot: nil)
        await harness.settle()

        #expect(posted.count == 1)
        #expect(harness.activity.events.count == 1)
    }

    @Test func aRestartDoesNotRepeatTheAlert() async {
        store.check(claude: claude(85), copilot: nil)
        let restarted = StoreHarness(store: saved)

        restarted.usageAlerts.check(claude: claude(85), copilot: nil)
        await restarted.settle()

        #expect(restarted.spies.notifications.posted.isEmpty)
        #expect(restarted.activity.events.isEmpty)
    }

    @Test func bothProvidersAreChecked() async throws {
        store.check(claude: claude(96), copilot: copilot(81))

        try await waitUntil { posted.count == 2 }
        #expect(Set(posted.map(Self.title)) == ["⏳ Claude session limit: 96% used", "⏳ Copilot premium limit: 81% used"])
    }

    @Test func aRefreshedLimitIsNotifiedWithItsOwnSymbol() async throws {
        store.check(claude: claude(85), copilot: nil)
        try await waitUntil { posted.count == 1 }

        store.check(claude: claude(0, resetsAt: .now.addingTimeInterval(18_000)), copilot: nil)

        try await waitUntil { posted.count == 2 }
        #expect(posted.last.map(Self.title) == "🔋 Claude session limit refreshed")
    }

    @Test func aMutedKindIsLoggedButNotNotified() async {
        harness.settings.values.setNotifies(.usageLimits, false)

        store.check(claude: claude(85), copilot: nil)
        await harness.settle()

        #expect(posted.isEmpty)
        #expect(harness.activity.events.count == 1)
    }

    @Test func noUsageGivesNothing() async {
        store.check(claude: nil, copilot: nil)
        await harness.settle()

        #expect(posted.isEmpty)
        #expect(harness.activity.events.isEmpty)
        #expect(saved.data(forKey: UsageAlertStore.stateKey) == nil)
    }

    private static func title(_ call: SpyUserNotificationRepository.Call) -> String {
        guard case .post(let title, _, _) = call else { return "" }
        return title
    }

    private static func target(_ call: SpyUserNotificationRepository.Call) -> ActivityTarget? {
        guard case .post(_, _, let target) = call else { return nil }
        return target
    }
}
