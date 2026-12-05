import Foundation
import Testing
@testable import DevHubDomain

@Suite struct AILaunchRecordPolicyTests {
    private func record(_ id: String, project: String = "/p", key: String = "k", sessionID: String? = "s") -> AILaunchRecord {
        AILaunchRecord(id: id, projectPath: project, touchpoint: .buildErrors, problemKey: key, tool: .claude, checkoutPath: "/p", sessionID: sessionID, sessionName: "Fix build", startedAt: .distantPast, folder: "/s/" + id)
    }

    @Test func aProjectKeepsItsLastHundredLaunches() {
        let records = (1...100).map { record("old-\($0)") } + [record("other", project: "/q")]

        let result = AILaunchRecordPolicy.appending(record("new"), to: records)

        #expect(result.first?.id == "new")
        #expect(result.filter { $0.projectPath == "/p" }.count == 100)
        #expect(result.contains { $0.id == "old-100" } == false)
        #expect(result.contains { $0.id == "other" })
    }

    @Test func theCurrentSessionNeedsTheSameProblemAndASessionID() {
        let records = [record("a", key: "k1"), record("b", key: "k2", sessionID: nil)]

        #expect(AILaunchRecordPolicy.current(touchpoint: .buildErrors, problemKey: "k1", projectPath: "/p", in: records)?.id == "a")
        #expect(AILaunchRecordPolicy.current(touchpoint: .buildErrors, problemKey: "k2", projectPath: "/p", in: records) == nil)
        #expect(AILaunchRecordPolicy.current(touchpoint: .crash, problemKey: "k1", projectPath: "/p", in: records) == nil)
    }

    @Test func anEarlierSessionIsOneOfAnotherProblem() {
        let records = [record("a", key: "k1")]

        #expect(AILaunchRecordPolicy.earlier(touchpoint: .buildErrors, problemKey: "k2", projectPath: "/p", in: records)?.id == "a")
        #expect(AILaunchRecordPolicy.earlier(touchpoint: .buildErrors, problemKey: "k1", projectPath: "/p", in: records) == nil)
    }
}
