import DevHubDomain
import Foundation
import Testing
@testable import DevHubPresentation

@Suite struct AIActivitySessionListMapperTests {
    @Test func theListCountsTheVisibleStates() {
        let sessions = ["a", "b", "c", "d"].map { AISessionSample.session(id: $0, cwd: "/tmp/DevHubTests/App") }
        let activities = [
            AIActivityFixture.activity(id: "a", state: .working),
            AIActivityFixture.activity(id: "b", state: .working),
            AIActivityFixture.activity(id: "c", state: .needsPermission),
            AIActivityFixture.activity(id: "x", state: .needsAnswer)
        ]

        let list = AIActivitySessionListMapper.list(scoped: sessions, visible: Array(sessions.prefix(3)), favorites: [], activities: activities)

        #expect(list.scopedCount == 4)
        #expect(list.visibleCount == 3)
        #expect(list.activityText == "2 working · 1 waits")
        #expect(list.sections.first?.title == "Active")
        #expect(list.sections.first?.rows.map(\.id) == ["c", "a", "b"])
    }

    @Test func noActivityNoText() {
        let sessions = [AISessionSample.root]

        let list = AIActivitySessionListMapper.list(scoped: sessions, visible: sessions, favorites: [], activities: [])

        #expect(list.activityText == nil)
        #expect(list.sections.map(\.title).contains("Active") == false)
    }
}
