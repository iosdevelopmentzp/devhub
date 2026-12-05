import DevHubDomain
import Foundation
import Testing
@testable import DevHubPresentation

@Suite struct AIActivitySessionMapperTests {
    @Test func aLiveSessionThatIsNotInTheListGetsARow() {
        let known = AISessionFixture.session
        let activities = [
            AIActivityFixture.activity(id: known.id, state: .working),
            AIActivityFixture.activity(id: "new", state: .needsPermission),
            AIActivityFixture.activity(id: "done", state: .finished),
            AIActivityFixture.activity(id: "idle", state: .idle),
            AIActivityFixture.activity(id: "unknown", state: .unknown)
        ]

        let sessions = AIActivitySessionMapper.missingSessions(from: activities, known: [known])

        #expect(sessions.map(\.id) == ["new", "done"])
    }

    @Test func theRowTakesTheFactsOfTheActivity() {
        let activity = AIActivityFixture.activity(id: "new", state: .working, provider: .copilot)

        let session = AIActivitySessionMapper.session(for: activity)

        #expect(session.provider == .copilot)
        #expect(session.title == "Session new")
        #expect(session.cwd == "/Users/dev/Projects/example-app")
        #expect(session.updatedAt == AIActivityFixture.start)
        #expect(session.folderExists)
    }

    @Test func anActivityWithoutANameIsCalledByItsFolder() {
        var activity = AIActivityFixture.activity(id: "new", state: .working)
        activity.name = ""

        #expect(AIActivitySessionMapper.session(for: activity).title == "example-app")
    }
}
