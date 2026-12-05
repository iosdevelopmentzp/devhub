import DevHubDomain
import DevHubUI
import Testing
@testable import DevHubPresentation

@Suite struct PullRequestDetailsAttentionMapperTests {
    private let summary = PullRequestSummaryFixture.request(iid: 7, source: "x", state: .opened, changesRequestedBy: ["kim", "me"])
    private let checksLaunch = AILaunchRequest(touchpoint: .ciChecks, problemKey: "c", subject: "!7", checkout: .branch("x"))
    private let threadsLaunch = AILaunchRequest(touchpoint: .reviewThreads, problemKey: "t", subject: "!7", checkout: .branch("x"))

    @Test func everyReasonGivesOneItemInOrder() throws {
        let attention = try #require(PullRequestDetailsAttentionMapper.attention(for: input(), words: .gitLab))

        #expect(attention.items.map(\.id) == ["checks", "changes", "threads", "ci", "review"])
        #expect(attention.items.map(\.text) == ["2 failed jobs", "changes requested by kim, you", "3 open threads", "CircleCI tool not ready", "1 file changed since your review"])
        #expect(attention.items.map(\.tint) == [.red, .red, .orange, .orange, .orange])
        #expect(attention.items.map(\.anchor) == [.checks, .overview, .conversation, .checks, .files])
    }

    @Test func failedChecksLaunchBeforeOpenThreads() throws {
        let both = try #require(PullRequestDetailsAttentionMapper.attention(for: input(), words: .gitLab))
        var threadsOnly = input()
        threadsOnly.checksLaunch = nil
        threadsOnly.failedJobCount = 0

        #expect(both.launch?.touchpoint == .ciChecks)
        #expect(try #require(PullRequestDetailsAttentionMapper.attention(for: threadsOnly, words: .gitLab)).launch?.touchpoint == .reviewThreads)
    }

    @Test func nothingToDoGivesNoLine() {
        var calm = input()
        calm.summary = PullRequestSummaryFixture.request(iid: 7, source: "x", state: .opened)
        calm.threadCount = 0
        calm.failedJobCount = 0
        calm.ciNotice = nil
        calm.reviewNotice = PullRequestDetailsModel.ReviewNotice(text: "No file changed since your review", icon: "checkmark.circle", tint: .green, hint: "", toggleTitle: nil)

        #expect(PullRequestDetailsAttentionMapper.attention(for: calm, words: .gitLab) == nil)
    }

    @Test func gitHubCountsFailedChecks() throws {
        var one = input()
        one.failedJobCount = 1

        #expect(try #require(PullRequestDetailsAttentionMapper.attention(for: one, words: .gitHub)).items.first?.text == "1 failed check")
    }

    private func input() -> PullRequestDetailsAttentionMapper.Input {
        PullRequestDetailsAttentionMapper.Input(
            summary: summary,
            username: "me",
            threadCount: 3,
            failedJobCount: 2,
            ciNotice: PullRequestDetailsModel.CINotice(text: "The circleci tool is not installed", command: "brew install circleci"),
            reviewNotice: PullRequestDetailsModel.ReviewNotice(text: "1 file changed since your review", icon: "arrow.triangle.2.circlepath", tint: .orange, hint: "Saved at your review", toggleTitle: "Show Only These"),
            checksLaunch: checksLaunch,
            threadsLaunch: threadsLaunch
        )
    }
}
