import DevHubDomain
import DevHubUI
import Testing
@testable import DevHubPresentation

@Suite struct PullRequestReviewMapperTests {
    @Test func everyReviewerLandsInOneLine() {
        let request = PullRequestSummaryFixture.request(iid: 1, source: "x", state: .opened, approvedBy: ["kim"], assignees: ["sam"], reviewers: ["kim", "lee", "me"], changesRequestedBy: ["me"])

        let lines = PullRequestReviewMapper.lines(for: request, username: "me", words: .gitLab)

        #expect(lines.map(\.id) == ["approved", "changes", "waiting", "assignees"])
        #expect(lines.map(\.title) == ["Approved by", "Changes requested", "Waiting for", "Assigned to"])
        #expect(lines[0].people.map(\.name) == ["kim"])
        #expect(lines[0].people[0].tint == .green)
        #expect(lines[0].people[0].hint == "kim approved this merge request")
        #expect(lines[1].people.map(\.name) == ["you"])
        #expect(lines[1].people[0].tint == .red)
        #expect(lines[1].people[0].hint == "You asked for changes before this merge request can merge")
        #expect(lines[2].people.map(\.name) == ["lee"])
        #expect(lines[2].people[0].tint == .orange)
        #expect(lines[3].people.map(\.name) == ["sam"])
        #expect(lines[1].people.map(\.avatarName) == ["me"])
    }

    @Test func aRequestedTeamWaitsAfterThePeople() {
        let request = PullRequestSummaryFixture.request(iid: 1, source: "x", state: .opened, reviewers: ["lee"], requestedTeams: ["example/ios"])

        let lines = PullRequestReviewMapper.lines(for: request, username: "me", words: .gitHub)

        #expect(lines.map(\.id) == ["waiting"])
        #expect(lines[0].people.map(\.name) == ["lee", "example/ios"])
        #expect(lines[0].people[1].systemImage == "person.3")
        #expect(lines[0].people.map(\.isTeam) == [false, true])
    }

    @Test func anOpenRequestWithoutReviewersSaysSo() {
        let lines = PullRequestReviewMapper.lines(for: PullRequestSummaryFixture.open, username: nil, words: .gitHub)

        #expect(lines.map(\.id) == ["waiting"])
        #expect(lines[0].title == "Reviewers")
        #expect(lines[0].people.isEmpty)
        #expect(lines[0].emptyText == "none requested")
    }

    @Test func anApprovedRequestWithoutOtherReviewersHasNoWaitingLine() {
        let request = PullRequestSummaryFixture.request(iid: 1, source: "x", state: .opened, approvedBy: ["kim"], reviewers: ["kim"])

        #expect(PullRequestReviewMapper.lines(for: request, username: nil, words: .gitLab).map(\.id) == ["approved"])
    }

    @Test func aMergedRequestListsNobodyAsWaiting() {
        let request = PullRequestSummaryFixture.request(iid: 1, source: "x", state: .merged, approvedBy: ["kim"], reviewers: ["kim", "lee"])

        #expect(PullRequestReviewMapper.lines(for: request, username: nil, words: .gitLab).map(\.id) == ["approved"])
        #expect(PullRequestReviewMapper.lines(for: PullRequestSummaryFixture.request(iid: 2, source: "y", state: .closed), username: nil, words: .gitLab).isEmpty)
    }
}
