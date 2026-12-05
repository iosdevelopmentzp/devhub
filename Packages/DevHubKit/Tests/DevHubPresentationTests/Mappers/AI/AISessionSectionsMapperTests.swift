import DevHubDomain
import DevHubUI
import Foundation
import Testing
@testable import DevHubPresentation

@Suite struct AISessionSectionsMapperTests {
    @Test func groupsByDayNewestFirst() throws {
        let calendar = Calendar.current
        let now = Date.now
        let yesterday = try #require(calendar.date(byAdding: .day, value: -1, to: now))
        let older = try #require(calendar.date(byAdding: .day, value: -10, to: now))
        let sessions = [
            session("older", updatedAt: older),
            session("today-1", updatedAt: now),
            session("yesterday", updatedAt: yesterday),
            session("today-2", updatedAt: now)
        ]

        let sections = AISessionSectionsMapper.sections(for: sessions, favorites: [], activities: [:])

        #expect(sections.map(\.title).prefix(2) == ["Today", "Yesterday"])
        #expect(sections.count == 3)
        #expect(sections[0].rows.map(\.id) == ["today-1", "today-2"])
        #expect(sections[1].rows.map(\.id) == ["yesterday"])
        #expect(sections[2].rows.map(\.id) == ["older"])
        #expect(sections[2].title == calendar.startOfDay(for: older).formatted(.dateTime.weekday(.wide).day().month(.wide)))
        #expect(sections[2].id == sections[2].title)
    }

    @Test func rowsUseTheRowMapper() {
        let sections = AISessionSectionsMapper.sections(for: [AISessionFixture.session], favorites: [], activities: [:])

        #expect(sections.first?.rows == [AISessionRowMapper.model(for: AISessionFixture.session, isFavorite: false, activity: nil)])
    }

    @Test func noSessionsGiveNoSections() {
        #expect(AISessionSectionsMapper.sections(for: [], favorites: [], activities: [:]).isEmpty)
    }

    @Test func favoritesComeFirstInTheirOwnSection() {
        let now = Date.now
        let sessions = [session("a", updatedAt: now), session("b", updatedAt: now), session("c", updatedAt: now)]

        let sections = AISessionSectionsMapper.sections(for: sessions, favorites: ["b"], activities: [:])

        #expect(sections.map(\.title) == ["Favorites", "Today"])
        #expect(sections[0].rows.map(\.id) == ["b"])
        #expect(sections[0].rows.map(\.isFavorite) == [true])
        #expect(sections[0].systemImage == "star.fill")
        #expect(sections[0].iconTint == .yellow)
        #expect(sections[0].detail == "1")
        #expect(sections[1].rows.map(\.id) == ["a", "c"])
        #expect(sections[1].detail == nil)
    }

    @Test func activeSessionsComeFirstWithTheWaitingOnesOnTop() {
        let now = Date.now
        let sessions = ["a", "b", "c", "d", "e"].map { session($0, updatedAt: now) }
        let activities = byID([
            AIActivityFixture.activity(id: "a", state: .working),
            AIActivityFixture.activity(id: "b", state: .finished),
            AIActivityFixture.activity(id: "c", state: .needsAnswer),
            AIActivityFixture.activity(id: "e", state: .needsPermission)
        ])

        let sections = AISessionSectionsMapper.sections(for: sessions, favorites: ["a", "d"], activities: activities)

        #expect(sections.map(\.title) == ["Active", "Favorites", "Today"])
        #expect(sections[0].rows.map(\.id) == ["c", "e", "a"])
        #expect(sections[0].rows.map(\.isFavorite) == [false, false, true])
        #expect(sections[0].detail == "3")
        #expect(sections[0].systemImage == "hand.raised.fill")
        #expect(sections[0].iconTint == .orange)
        #expect(sections[1].rows.map(\.id) == ["d"])
        #expect(sections[2].rows.map(\.id) == ["b"])
        #expect(sections[2].rows.first?.activityBadge?.tag.text == "Finished")
    }

    @Test func onlyWorkingSessionsGiveABlueSection() {
        let sessions = [session("a", updatedAt: .now)]
        let activities = byID([AIActivityFixture.activity(id: "a", state: .working)])

        let sections = AISessionSectionsMapper.sections(for: sessions, favorites: [], activities: activities)

        #expect(sections.map(\.title) == ["Active"])
        #expect(sections[0].systemImage == "bolt.fill")
        #expect(sections[0].iconTint == .blue)
    }

    @Test func idleAndFinishedSessionsGiveNoActiveSection() {
        let sessions = [session("a", updatedAt: .now), session("b", updatedAt: .now)]
        let activities = byID([AIActivityFixture.activity(id: "a", state: .idle), AIActivityFixture.activity(id: "b", state: .finished)])

        let sections = AISessionSectionsMapper.sections(for: sessions, favorites: [], activities: activities)

        #expect(sections.map(\.title) == ["Today"])
    }

    private func byID(_ activities: [AIActivity]) -> [AIActivity.ID: AIActivity] {
        Dictionary(uniqueKeysWithValues: activities.map { ($0.id, $0) })
    }

    private func session(_ id: String, updatedAt: Date) -> AISession {
        AISession(
            id: id,
            provider: .claude,
            title: "Session \(id)",
            lastPrompt: nil,
            cwd: AISessionFixture.session.cwd,
            gitBranch: nil,
            startedAt: nil,
            updatedAt: updatedAt,
            folderExists: true
        )
    }
}
