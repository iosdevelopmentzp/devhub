import Foundation
import DevHubDomain
import DevHubUI

enum UsageAlertNoticeMapper {

    static func notice(for alert: UsageAlert, now: Date) -> UsageAlertNotice {
        let name = limitName(for: alert)
        switch alert.kind {
        case .reached:
            return UsageAlertNotice(title: "\(name): \(alert.limit.percentText) used", body: resetText(for: alert.limit.resetsAt, now: now), isRefresh: false)
        case .refreshed:
            return UsageAlertNotice(title: "\(name) refreshed", body: "Now \(alert.limit.percentText) used.", isRefresh: true)
        }
    }

    static func limitName(for alert: UsageAlert) -> String {
        let parts = alert.limit.title.components(separatedBy: " · ")
        let head = parts[0].lowercased()
        let scope = parts.dropFirst().joined(separator: " · ")
        let name = "\(providerName(alert.provider)) \(head) limit"
        guard scope.isEmpty == false else { return name }
        return "\(name) (\(scope))"
    }

    private static func providerName(_ provider: UsageAlert.Provider) -> String {
        switch provider {
        case .claude: "Claude"
        case .copilot: "Copilot"
        }
    }

    private static func resetText(for resetsAt: Date?, now: Date) -> String? {
        guard let resetsAt else { return nil }
        let interval = resetsAt.timeIntervalSince(now)
        if interval < 86400, let countdown = Countdown.text(interval) {
            return "Resets in \(countdown)."
        }
        return "Resets \(resetsAt.formatted(.dateTime.weekday(.abbreviated).hour().minute()))."
    }
}
