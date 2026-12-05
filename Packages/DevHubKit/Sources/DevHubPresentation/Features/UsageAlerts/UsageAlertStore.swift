import Foundation
import Observation
import DevHubDomain

@MainActor
@Observable
final class UsageAlertStore {
    @ObservationIgnored private let store: any KeyValueStore
    @ObservationIgnored private let activity: ActivityLog
    @ObservationIgnored private let deliver: (UsageAlertNotice) -> Void
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private var state: UsageAlertState

    static let stateKey = "usage.alerts"

    init(store: any KeyValueStore, activity: ActivityLog, deliver: @escaping (UsageAlertNotice) -> Void, now: @escaping () -> Date) {
        self.store = store
        self.activity = activity
        self.deliver = deliver
        self.now = now
        state = store.decode(UsageAlertState.self, forKey: Self.stateKey) ?? UsageAlertState()
    }

    func check(claude: ClaudeUsage?, copilot: CopilotUsage?) {
        let date = now()
        var next = state
        var alerts: [UsageAlert] = []
        for (provider, limits) in [(UsageAlert.Provider.claude, claude?.limits), (.copilot, copilot?.limits)] {
            guard let limits else { continue }
            let outcome = UsageAlertPolicy.evaluate(limits, provider: provider, state: next, now: date)
            alerts += outcome.alerts
            next = outcome.state
        }
        guard next != state else { return }
        state = next
        store.encode(next, forKey: Self.stateKey)
        alerts.map { UsageAlertNoticeMapper.notice(for: $0, now: date) }.forEach(post)
    }

    private func post(_ notice: UsageAlertNotice) {
        activity.log(notice.title, detail: notice.body ?? "", outcome: .info, kind: .usageLimits, target: .aiSessions)
        deliver(notice)
    }
}
