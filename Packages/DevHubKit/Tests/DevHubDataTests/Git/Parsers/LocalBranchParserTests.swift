import DevHubDomain
import Foundation
import Testing
@testable import DevHubData

@Suite struct LocalBranchParserTests {
    private static let refs = [
        "main\torigin/main\t\t1000\t/Users/me/App\tkim\taaa111\t<Kim@Example.com>\tInitial",
        "feature\torigin/feature\t\t3000\t\tsam\tbbb222\t<sam@example.com>\tFeature work",
        "old\t\t\t2000\t\t\tccc333\t\tOld work",
        "visited\torigin/visited\tahead 1\t500\t\tme\tddd444\t<me@example.com>\tVisited work\twith a tab",
        "gone\torigin/gone\tgone\t100\t",
        "broken\tline",
    ].joined(separator: "\n")

    private let branches = LocalBranchParser.parse(
        refs,
        merged: ["main", "feature", "visited", "old"],
        visits: ["visited": Date(timeIntervalSince1970: 5000)],
        remote: "origin"
    )

    @Test func sortsByLastVisitedThenCommitDate() {
        #expect(branches.map(\.name) == ["visited", "feature", "old", "main", "gone"])
    }

    @Test func mergedFlagFollowsThePolicy() {
        let merged = Dictionary(uniqueKeysWithValues: branches.map { ($0.name, $0.isMerged) })

        #expect(merged == ["visited": false, "feature": true, "old": false, "main": true, "gone": false])
    }

    @Test func readsTrackingSubjectDateAndWorktree() throws {
        let main = try #require(branches.first { $0.name == "main" })
        let visited = try #require(branches.first { $0.name == "visited" })
        let gone = try #require(branches.first { $0.name == "gone" })

        #expect(main.upstream == "origin/main")
        #expect(main.subject == "Initial")
        #expect(main.commitDate == Date(timeIntervalSince1970: 1000))
        #expect(main.worktreePath == "/Users/me/App")
        #expect(main.author == "kim")
        #expect(visited.subject == "Visited work\twith a tab")
        #expect(gone.author == nil)
        #expect(main.lastVisited == nil)
        #expect(visited.ahead == 1)
        #expect(visited.lastVisited == Date(timeIntervalSince1970: 5000))
        #expect(visited.worktreePath == nil)
        #expect(gone.isGone)
        #expect(gone.subject == "")
    }

    @Test func readsTheTipHashAndTheAuthorEmail() throws {
        let main = try #require(branches.first { $0.name == "main" })
        let old = try #require(branches.first { $0.name == "old" })
        let gone = try #require(branches.first { $0.name == "gone" })

        #expect(main.tipHash == "aaa111")
        #expect(main.authorEmail == "kim@example.com")
        #expect(old.tipHash == "ccc333")
        #expect(old.authorEmail == nil)
        #expect(gone.tipHash == nil)
    }
}
