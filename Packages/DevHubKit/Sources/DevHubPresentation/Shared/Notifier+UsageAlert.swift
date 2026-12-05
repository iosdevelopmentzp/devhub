import Foundation
import DevHubDomain

extension Notifier {
    func notify(_ notice: UsageAlertNotice) {
        notify(.usageLimits, symbol: notice.isRefresh ? .usageRefreshed : .usageLimit, title: notice.title, body: notice.body, target: .aiSessions)
    }
}
