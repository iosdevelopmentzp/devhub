import Foundation
import DevHubDomain
import DevHubUI

enum AIActivityBadgeMapper {
    static let openHint = "This session is open in a terminal"

    static func badge(for activity: AIActivity?) -> AIActivityBadge? {
        guard let activity else { return nil }
        let tool = AISessionRowMapper.toolTitle(for: activity.provider)
        switch activity.state {
        case .working:
            return AIActivityBadge(
                tag: TagModel("Working", tint: .blue, hint: "\(tool) works on a turn. The time shows how long the turn runs"),
                isLive: true,
                turnStartedAt: activity.turnStartedAt
            )
        case .needsPermission:
            return AIActivityBadge(tag: TagModel("Needs permission", tint: .orange, systemImage: "hand.raised.fill", hint: permissionHint(for: activity, tool: tool)), isLive: false, turnStartedAt: nil)
        case .needsAnswer:
            return AIActivityBadge(tag: TagModel("Asked a question", tint: .orange, systemImage: "questionmark.bubble.fill", hint: "\(tool) asked a question in its terminal"), isLive: false, turnStartedAt: nil)
        case .finished:
            return AIActivityBadge(tag: TagModel("Finished", tint: .green, systemImage: "checkmark.circle.fill", hint: "The last turn ended. The badge goes away 10 minutes after the end of the turn"), isLive: false, turnStartedAt: nil)
        case .idle, .unknown:
            return nil
        }
    }

    static func isOpen(_ activity: AIActivity?) -> Bool {
        activity?.processID != nil
    }

    private static func permissionHint(for activity: AIActivity, tool: String) -> String {
        guard activity.isGuess else { return "\(tool) waits for a permission in its terminal" }
        return "No new record for 15 seconds after a tool call: \(tool) may wait for a permission in its terminal"
    }
}
