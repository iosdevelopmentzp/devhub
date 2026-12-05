import SwiftUI
import DevHubDomain
import DevHubUI

struct AIActivityBadgeView: View {
    let badge: AIActivityBadge

    var body: some View {
        HStack(spacing: Space.xs) {
            StatusBadge(model: badge.tag, isLive: badge.isLive)
            if let start = badge.turnStartedAt {
                Text(start, style: .timer)
                    .font(Typo.meta)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .fixedSize()
                    .hint("The time of the turn")
            }
        }
    }
}

#Preview {
    VStack(alignment: .leading, spacing: Space.s) {
        AIActivityBadgeView(badge: AIActivityBadge(tag: TagModel("Working", tint: .blue), isLive: true, turnStartedAt: .now.addingTimeInterval(-245)))
        AIActivityBadgeView(badge: AIActivityBadge(tag: TagModel("Needs permission", tint: .orange, systemImage: "hand.raised.fill"), isLive: false, turnStartedAt: nil))
        AIActivityBadgeView(badge: AIActivityBadge(tag: TagModel("Asked a question", tint: .orange, systemImage: "questionmark.bubble.fill"), isLive: false, turnStartedAt: nil))
        AIActivityBadgeView(badge: AIActivityBadge(tag: TagModel("Finished", tint: .green, systemImage: "checkmark.circle.fill"), isLive: false, turnStartedAt: nil))
    }
    .padding()
    .previewEnvironment()
}
