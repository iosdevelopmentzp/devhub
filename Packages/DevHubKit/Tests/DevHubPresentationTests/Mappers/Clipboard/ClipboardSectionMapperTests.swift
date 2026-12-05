import DevHubDomain
import Foundation
import Testing
@testable import DevHubPresentation

@Suite struct ClipboardSectionMapperTests {
    private static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    private static let items = [ClipboardSample.yesterday, ClipboardSample.snippet, ClipboardSample.screenshot, ClipboardSample.branch]

    @Test func pinnedComesFirstThenTheDaysNewestFirst() {
        let sections = sections(Self.items)

        #expect(sections.map(\.title) == ["Pinned", "Today", "Yesterday"])
        #expect(sections.map { $0.rows.map(\.id) } == [["snippet"], ["branch", "shot"], ["old"]])
    }

    @Test(arguments: [
        (ClipboardKindFilter.all, ["snippet", "branch", "shot", "old"]),
        (.text, ["snippet", "branch", "old"]),
        (.images, ["shot"]),
    ])
    func theKindFilterHolds(kind: ClipboardKindFilter, expected: [String]) {
        #expect(sections(Self.items, kind: kind).flatMap(\.rows).map(\.id) == expected)
    }

    @Test(arguments: [
        ("abc-123", ["branch"]),
        ("STATUS", ["snippet"]),
        ("preview", ["shot"]),
        ("  ", ["snippet", "branch", "shot", "old"]),
        ("nothing", []),
    ])
    func theQueryMatchesTextNameAndApp(query: String, expected: [String]) {
        #expect(sections(Self.items, query: query).flatMap(\.rows).map(\.id) == expected)
    }

    @Test func noItemsGiveNoSections() {
        #expect(sections([]).isEmpty)
    }

    private func sections(_ items: [ClipboardItem], kind: ClipboardKindFilter = .all, query: String = "") -> [ClipboardSectionModel] {
        ClipboardSectionMapper.sections(items: items, kind: kind, query: query, now: ClipboardSample.start, calendar: Self.calendar)
    }
}
