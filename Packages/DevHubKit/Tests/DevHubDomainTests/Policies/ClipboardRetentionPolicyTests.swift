import Foundation
import Testing
@testable import DevHubDomain

@Suite struct ClipboardRetentionPolicyTests {
    private typealias Fixture = ClipboardFixture

    private static let limits = ClipboardLimits(textBytes: 100, textCount: 2, imageBytes: 1_000, imageCount: 1)

    @Test func theNewestTextsAndImagesStayUpToTheirCount() {
        let items = [
            Fixture.text("t1", at: Fixture.at(-1)),
            Fixture.text("t2", at: Fixture.at(-2)),
            Fixture.text("t3", at: Fixture.at(-3)),
            Fixture.image("i1", at: Fixture.at(-4)),
            Fixture.image("i2", at: Fixture.at(-5)),
        ]

        #expect(ids(items) == ["t1", "t2", "i1"])
    }

    @Test(arguments: [(1, ["new"]), (7, ["new", "week"]), (30, ["new", "week", "month"])])
    func itemsOlderThanTheKeepTimeGo(keepDays: Int, expected: [String]) {
        let items = [
            Fixture.text("new", at: Fixture.daysAgo(0.5)),
            Fixture.image("week", at: Fixture.daysAgo(6)),
            Fixture.text("month", at: Fixture.daysAgo(29)),
        ]
        let limits = ClipboardLimits(textBytes: 100, textCount: 10, imageBytes: 1_000, imageCount: 10)

        #expect(ClipboardRetentionPolicy.retained(items, limits: limits, keepDays: keepDays, now: Fixture.start).map(\.id) == expected)
    }

    @Test func pinnedItemsStayAndDoNotCount() {
        let items = [
            Fixture.text("p1", at: Fixture.daysAgo(90), pin: "Old"),
            Fixture.image("p2", at: Fixture.daysAgo(90), bytes: 5_000, pin: ""),
            Fixture.text("t1", at: Fixture.at(-1)),
            Fixture.text("t2", at: Fixture.at(-2)),
            Fixture.image("i1", at: Fixture.at(-3)),
        ]

        #expect(ids(items) == ["t1", "t2", "i1", "p1", "p2"])
    }

    @Test func anItemOverTheSizeLimitGoes() {
        let items = [Fixture.text("big", bytes: 101), Fixture.image("huge", bytes: 1_001), Fixture.text("small", at: Fixture.at(-1), bytes: 100)]

        #expect(ids(items) == ["small"])
    }

    @Test func theOrderIsNewestFirst() {
        let items = [Fixture.text("b", at: Fixture.at(-5)), Fixture.text("a", at: Fixture.at(-1))]

        #expect(ClipboardRetentionPolicy.ordered(items).map(\.id) == ["a", "b"])
    }

    private func ids(_ items: [ClipboardItem]) -> [String] {
        ClipboardRetentionPolicy.retained(items, limits: Self.limits, keepDays: 7, now: Fixture.start).map(\.id)
    }
}
