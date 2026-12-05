import DevHubDomain
import Foundation
import Testing
@testable import DevHubPresentation

@Suite struct ReviewThreadLaunchMapperTests {
    private let lines = ["@@ -1,9 +1,9 @@", " 1", " 2", " 3", " 4", " 5", " 6", "-7", "+7", " 8", " 9", "@@ -40 +40 @@", " 40"]

    @Test func theDiffLinesEndShortlyAfterTheThreadLine() {
        #expect(ReviewThreadLaunchMapper.diffLines(at: 7, in: lines) == [" 2", " 3", " 4", " 5", " 6", "-7", "+7", " 8"])
    }

    @Test func theDiffLinesStopAtTheHunkHeaderAndTheNextHunk() {
        #expect(ReviewThreadLaunchMapper.diffLines(at: 2, in: lines) == ["@@ -1,9 +1,9 @@", " 1", " 2", " 3", " 4"])
        #expect(ReviewThreadLaunchMapper.diffLines(at: 10, in: lines) == [" 5", " 6", "-7", "+7", " 8", " 9"])
    }

    @Test func anIndexOutsideTheLinesGivesNothing() {
        #expect(ReviewThreadLaunchMapper.diffLines(at: 99, in: lines).isEmpty)
        #expect(ReviewThreadLaunchMapper.diffLines(at: -1, in: lines).isEmpty)
    }

    @Test func theProblemKeyFollowsTheThreadAndItsReplies() {
        let summary = PullRequestSummaryFixture.open
        let thread = ReviewThread(id: "t1", noteID: nil, author: "sam", body: "Move", filePath: nil, line: nil, isOnOldLine: false, replies: [])
        let answered = ReviewThread(id: "t1", noteID: nil, author: "sam", body: "Move", filePath: nil, line: nil, isOnOldLine: false, replies: [PullRequestNote(author: "me", body: "Done")])

        let first = ReviewThreadLaunchMapper.request(for: thread, diffLines: [], noteURL: nil, summary: summary, words: .gitHub)
        let same = ReviewThreadLaunchMapper.request(for: thread, diffLines: [], noteURL: nil, summary: summary, words: .gitHub)
        let later = ReviewThreadLaunchMapper.request(for: answered, diffLines: [], noteURL: nil, summary: summary, words: .gitHub)

        #expect(first.problemKey == same.problemKey)
        #expect(first.problemKey != later.problemKey)
        #expect(first.subject == "#21")
        #expect(first.values["pr"] == "#21")
        #expect(first.values["branch"] == "feature/login")
        #expect(first.values["base_branch"] == "dev")
        #expect(first.values["file"] == "")
    }
}
