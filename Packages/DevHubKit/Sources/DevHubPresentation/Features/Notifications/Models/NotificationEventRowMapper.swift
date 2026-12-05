import Foundation
import DevHubDomain
import DevHubUI

enum NotificationEventRowMapper {

    static func model(for event: ActivityEvent, words: CodeHostWords) -> NotificationEventRowModel {
        NotificationEventRowModel(
            id: event.id,
            icon: icon(for: event.kind, outcome: event.outcome),
            iconTint: tint(for: event.outcome),
            iconHint: iconHint(for: event, words: words),
            title: event.title,
            detail: event.detail,
            dateText: event.date.relativeDescription,
            placeText: event.kind.map { NotificationKindText.shortTitle(for: $0, words: words) },
            target: event.target,
            openHint: event.target.map { ActivityRowMapper.openHint(for: $0, words: words) }
        )
    }

    static func icon(for kind: NotificationKind?, outcome: ActivityEvent.Outcome) -> String {
        guard let kind else { return icon(for: outcome) }
        switch kind {
        case .build: return "hammer"
        case .tests: return "checkmark.diamond"
        case .reviewRequests: return "eye"
        case .reviewReminders: return "clock"
        case .requestReviews: return "checkmark.seal"
        case .requestChecks, .requestChecksPassed, .baseBranchChecks: return "checklist"
        case .requestApprovals: return "hand.raised"
        case .requestComments: return "bubble.left"
        case .requestClosed: return "arrow.triangle.merge"
        case .watched: return "binoculars"
        case .inbox: return "tray"
        case .crashes: return "exclamationmark.triangle"
        case .scripts: return "terminal"
        case .utilities: return "film"
        case .aiSessions: return "sparkles"
        case .usageLimits: return "gauge.with.dots.needle.67percent"
        }
    }

    static func tint(for outcome: ActivityEvent.Outcome) -> Tint {
        switch outcome {
        case .success: .green
        case .failure: .red
        case .info: .secondary
        }
    }

    private static func icon(for outcome: ActivityEvent.Outcome) -> String {
        switch outcome {
        case .success: "checkmark"
        case .failure: "xmark"
        case .info: "bell"
        }
    }

    private static func iconHint(for event: ActivityEvent, words: CodeHostWords) -> String {
        let kind = event.kind.map { NotificationKindText.title(for: $0, words: words) } ?? "Other events"
        return "\(kind) · \(outcomeText(event.outcome))"
    }

    private static func outcomeText(_ outcome: ActivityEvent.Outcome) -> String {
        switch outcome {
        case .success: "succeeded"
        case .failure: "failed"
        case .info: "for your information"
        }
    }
}
