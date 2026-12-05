import DevHubDomain
import DevHubUI
import Foundation
import Testing
@testable import DevHubPresentation

@Suite struct NotificationEventRowMapperTests {
    @Test(arguments: [
        (NotificationKind.build, "hammer"),
        (.tests, "checkmark.diamond"),
        (.reviewRequests, "eye"),
        (.reviewReminders, "clock"),
        (.requestReviews, "checkmark.seal"),
        (.requestChecks, "checklist"),
        (.requestChecksPassed, "checklist"),
        (.baseBranchChecks, "checklist"),
        (.requestApprovals, "hand.raised"),
        (.requestComments, "bubble.left"),
        (.requestClosed, "arrow.triangle.merge"),
        (.watched, "binoculars"),
        (.inbox, "tray"),
        (.crashes, "exclamationmark.triangle"),
        (.scripts, "terminal"),
        (.utilities, "film"),
        (.aiSessions, "sparkles"),
        (.usageLimits, "gauge.with.dots.needle.67percent")
    ])
    func theKindChoosesTheIcon(kind: NotificationKind, icon: String) {
        #expect(NotificationEventRowMapper.icon(for: kind, outcome: .info) == icon)
        #expect(NotificationEventRowMapper.icon(for: kind, outcome: .failure) == icon)
    }

    @Test func everyKindHasAnIcon() {
        for kind in NotificationKind.allCases {
            #expect(NotificationEventRowMapper.icon(for: kind, outcome: .success).isEmpty == false)
        }
    }

    @Test func anEventWithoutAKindTakesTheIconOfItsResult() {
        #expect(NotificationEventRowMapper.icon(for: nil, outcome: .success) == "checkmark")
        #expect(NotificationEventRowMapper.icon(for: nil, outcome: .failure) == "xmark")
        #expect(NotificationEventRowMapper.icon(for: nil, outcome: .info) == "bell")
    }

    @Test func theResultChoosesTheTint() {
        #expect(NotificationEventRowMapper.tint(for: .success) == .green)
        #expect(NotificationEventRowMapper.tint(for: .failure) == .red)
        #expect(NotificationEventRowMapper.tint(for: .info) == .secondary)
    }

    @Test func aBuildEventShowsItsTextPlaceAndOpenHint() {
        let event = ActivityEvent(id: UUID(), title: "Build failed", detail: "ExampleApp · Debug", date: .now, outcome: .failure, kind: .build, target: .build)

        let model = NotificationEventRowMapper.model(for: event, words: .gitHub)

        #expect(model.id == event.id)
        #expect(model.icon == "hammer")
        #expect(model.iconTint == .red)
        #expect(model.iconHint == "Builds · failed")
        #expect(model.title == "Build failed")
        #expect(model.detail == "ExampleApp · Debug")
        #expect(model.dateText.isEmpty == false)
        #expect(model.placeText == "Build")
        #expect(model.target == .build)
        #expect(model.openHint == "Open the run bar in the Simulators tab")
    }

    @Test func anEventWithoutKindOrTargetHasNoPlaceAndNoOpenAction() {
        let event = ActivityEvent(id: UUID(), title: "Ran Rebase onto dev", detail: "rebase-dev.sh", date: .now, outcome: .success)

        let model = NotificationEventRowMapper.model(for: event, words: .gitHub)

        #expect(model.icon == "checkmark")
        #expect(model.iconHint == "Other events · succeeded")
        #expect(model.placeText == nil)
        #expect(model.openHint == nil)
    }

    @Test func thePreviewBuilds() {
        #expect(NotificationEventRowModel.preview.iconTint == .green)
        #expect(NotificationEventRowModel.preview.placeText == "Build")
    }
}
