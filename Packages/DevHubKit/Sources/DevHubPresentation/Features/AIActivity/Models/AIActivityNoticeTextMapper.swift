import Foundation
import DevHubDomain
import DevHubUI

enum AIActivityNoticeTextMapper {
    static func text(for notice: AIActivityNotice) -> AIActivityNoticeText {
        switch notice {
        case .needsPermission(let activity) where activity.isGuess:
            AIActivityNoticeText(
                style: .needsUser,
                title: "\(toolName(activity.provider)) may wait for you",
                body: "\(place(of: activity)). A tool call has had no output for \(Int(AIActivityPolicy.guessDelay)) seconds."
            )
        case .needsPermission(let activity):
            AIActivityNoticeText(style: .needsUser, title: "\(toolName(activity.provider)) needs your permission", body: place(of: activity))
        case .needsAnswer(let activity):
            AIActivityNoticeText(style: .needsUser, title: "\(toolName(activity.provider)) asked a question", body: place(of: activity))
        case .finished(let activity):
            AIActivityNoticeText(style: .finished, title: "\(toolName(activity.provider)) finished", body: finishedBody(activity))
        case .more(let count):
            AIActivityNoticeText(style: .summary, title: "\(CountText.count(count, "more AI session")) changed", body: "Open the AI tab to see them.")
        }
    }

    static func symbol(for style: AIActivityNoticeText.Style) -> NotificationSymbol {
        switch style {
        case .needsUser: .needsYou
        case .finished: .success
        case .summary: .aiSession
        }
    }

    static func toolName(_ provider: AIProvider) -> String {
        switch provider {
        case .claude: "Claude Code"
        case .copilot: "Copilot CLI"
        }
    }

    private static func place(of activity: AIActivity) -> String {
        let folder = activity.folderName
        guard activity.name != folder, folder.isEmpty == false else { return activity.name }
        return "\(activity.name) · \(folder)"
    }

    private static func finishedBody(_ activity: AIActivity) -> String {
        guard let duration = AIActivityNoticePolicy.finishedDuration(of: activity) else { return place(of: activity) }
        return "\(place(of: activity)) · the turn took \(WorkTime.text(seconds: Int(duration)))"
    }
}
