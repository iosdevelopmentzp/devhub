import Foundation
import Testing
import DevHubDomain
@testable import DevHubPresentation

@Suite struct UsageAlertNoticeMapperTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func alert(_ provider: UsageAlert.Provider = .claude, title: String = "Session", percent: Double = 80, resetsAt: Date? = nil, kind: UsageAlert.Kind) -> UsageAlert {
        UsageAlert(provider: provider, limit: UsageLimit(id: "five_hour", title: title, usedFraction: percent / 100, resetsAt: resetsAt), kind: kind)
    }

    @Test(arguments: [
        (UsageAlert.Provider.claude, "Session", "Claude session limit"),
        (.claude, "Week · all", "Claude week limit (all)"),
        (.claude, "Week · Opus", "Claude week limit (Opus)"),
        (.copilot, "Premium", "Copilot premium limit")
    ])
    func theLimitNameNamesTheProviderAndTheScope(provider: UsageAlert.Provider, title: String, expected: String) {
        #expect(UsageAlertNoticeMapper.limitName(for: alert(provider, title: title, kind: .refreshed)) == expected)
    }

    @Test func aStepNamesThePercentAndTheReset() {
        let notice = UsageAlertNoticeMapper.notice(for: alert(percent: 97, resetsAt: now.addingTimeInterval(7_200), kind: .reached(step: 95)), now: now)

        #expect(notice.title == "Claude session limit: 97% used")
        #expect(notice.body?.hasPrefix("Resets in ") == true)
        #expect(notice.isRefresh == false)
    }

    @Test func aStepWithoutResetTimeHasNoBody() {
        let notice = UsageAlertNoticeMapper.notice(for: alert(.copilot, title: "Premium", kind: .reached(step: 80)), now: now)

        #expect(notice.title == "Copilot premium limit: 80% used")
        #expect(notice.body == nil)
    }

    @Test func refreshedNamesTheNewUse() {
        let notice = UsageAlertNoticeMapper.notice(for: alert(percent: 0, kind: .refreshed), now: now)

        #expect(notice.title == "Claude session limit refreshed")
        #expect(notice.body == "Now 0% used.")
        #expect(notice.isRefresh)
    }
}
