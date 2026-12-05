import DevHubDomain
import DevHubUI
import Foundation
import Testing
@testable import DevHubPresentation

@Suite struct AIActivityBadgeMapperTests {
    @Test func oneBadgePerState() {
        let cases: [(AIActivityState, String?, Tint?, String?, Bool)] = [
            (.working, "Working", .blue, nil, true),
            (.needsPermission, "Needs permission", .orange, "hand.raised.fill", false),
            (.needsAnswer, "Asked a question", .orange, "questionmark.bubble.fill", false),
            (.finished, "Finished", .green, "checkmark.circle.fill", false),
            (.idle, nil, nil, nil, false),
            (.unknown, nil, nil, nil, false)
        ]

        for (state, text, tint, image, isLive) in cases {
            let badge = AIActivityBadgeMapper.badge(for: AIActivityFixture.activity(id: "a", state: state))
            #expect(badge?.tag.text == text, "\(state)")
            #expect(badge?.tag.tint == tint, "\(state)")
            #expect(badge?.tag.systemImage == image, "\(state)")
            #expect((badge?.isLive ?? false) == isLive, "\(state)")
        }
    }

    @Test func onlyAWorkingSessionShowsTheTimeOfTheTurn() {
        #expect(AIActivityBadgeMapper.badge(for: AIActivityFixture.activity(id: "a", state: .working))?.turnStartedAt == AIActivityFixture.start)
        #expect(AIActivityBadgeMapper.badge(for: AIActivityFixture.activity(id: "a", state: .needsPermission))?.turnStartedAt == nil)
        #expect(AIActivityBadgeMapper.badge(for: AIActivityFixture.activity(id: "a", state: .finished))?.turnStartedAt == nil)
    }

    @Test func aGuessSaysThatTheSessionMayWait() {
        var activity = AIActivityFixture.activity(id: "a", state: .needsPermission)
        #expect(AIActivityBadgeMapper.badge(for: activity)?.tag.hint == "Claude Code waits for a permission in its terminal")

        activity.isGuess = true

        #expect(AIActivityBadgeMapper.badge(for: activity)?.tag.hint == "No new record for 15 seconds after a tool call: Claude Code may wait for a permission in its terminal")
    }

    @Test func theHintNamesTheTool() {
        let copilot = AIActivityFixture.activity(id: "a", state: .needsAnswer, provider: .copilot)

        #expect(AIActivityBadgeMapper.badge(for: copilot)?.tag.hint == "Copilot CLI asked a question in its terminal")
    }

    @Test func noActivityNoBadge() {
        #expect(AIActivityBadgeMapper.badge(for: nil) == nil)
    }

    @Test func aSessionIsOpenWhileItsProcessIsKnown() {
        #expect(AIActivityBadgeMapper.isOpen(AIActivityFixture.activity(id: "a", state: .idle)))
        #expect(AIActivityBadgeMapper.isOpen(AIActivityFixture.activity(id: "a", state: .working, processID: nil)) == false)
        #expect(AIActivityBadgeMapper.isOpen(nil) == false)
    }
}
