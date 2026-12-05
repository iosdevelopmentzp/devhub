import DevHubDomain
import DevHubUI
import Foundation
import Testing
@testable import DevHubPresentation

@Suite struct PullRequestStatusMapperTests {
    private let now = Date(timeIntervalSince1970: 1_000_000_000)

    // MARK: Checks

    @Test(arguments: [
        (CheckStatus.success, 1.0, Tint.green, "checkmark", false),
        (.failed, 1, .red, "xmark", false),
        (.running, 0, .blue, "arrow.triangle.2.circlepath", true),
        (.pending, 0, .blue, "clock", false),
        (.manual, 1, .orange, "pause.fill", false),
        (.canceled, 1, .secondary, "xmark", false),
    ])
    func theRingFollowsTheChecks(status: CheckStatus, fraction: Double, tint: Tint, systemImage: String, isLive: Bool) throws {
        let request = request(pipeline: PipelineInfo(status: status, webURL: nil, updatedAt: nil, failedJobCount: status == .failed ? 2 : 0))

        let ring = try #require(checks(request).value)

        #expect(ring.fraction == fraction)
        #expect(ring.tint == tint)
        #expect(ring.systemImage == systemImage)
        #expect(ring.isLive == isLive)
        #expect(ring.hint.isEmpty == false)
    }

    @Test func aJobOnHoldPausesTheRing() throws {
        let request = request(pipeline: PipelineInfo(status: .running, webURL: nil, updatedAt: nil))

        let ring = try #require(checks(request, onHold: [7: ["approve-release"]]).value)

        #expect(ring.tint == .orange)
        #expect(ring.systemImage == "pause.fill")
        #expect(ring.isLive == false)
        #expect(ring.hint.contains("approve-release"))
    }

    @Test func theDetailsGiveThePassedShare() throws {
        let request = request(pipeline: PipelineInfo(status: .running, webURL: nil, updatedAt: nil))
        let jobs = [job(.success), job(.success), job(.skipped), job(.running)]

        let ring = try #require(checks(request, jobs: jobs).value)

        #expect(ring.fraction == 0.75)
        #expect(ring.hint.hasPrefix("3 of 4 jobs passed. "))
    }

    @Test func noPipelineIsALoadedValueThatIsNotLoading() throws {
        let ring = try #require(checks(request(pipeline: nil)).value)

        #expect(ring.fraction == 0)
        #expect(ring.tint == .secondary)
        #expect(ring.systemImage == "minus")
        #expect(ring.hint == "No pipeline on the last commit")
    }

    @Test(arguments: [MergeReadiness.ciStillRunning, .ciMustPass, .other("checking"), .other("unchecked")])
    func checksThatTheHostHasNotSentAreLoading(detail: MergeReadiness) {
        let request = request(detail: detail, pipeline: nil)

        #expect(checks(request) == .loading(hint: "GitLab has not sent the pipeline of this merge request yet"))
    }

    @Test func aClosedRequestWithoutChecksIsNotLoading() {
        let request = request(state: .merged, detail: .ciStillRunning, pipeline: nil)

        #expect(checks(request).value?.systemImage == "minus")
    }

    @Test func aStateDevHubCannotReadFails() {
        let request = request(pipeline: PipelineInfo(status: .other("strange"), webURL: nil, updatedAt: nil))

        #expect(checks(request) == .failed(reason: "GitLab sent the pipeline state “strange”, which DevHub cannot read"))
    }

    // MARK: Review

    @Test func changesRequestedWinOverApprovals() {
        let request = request(approvedBy: ["kim"], changesRequestedBy: ["me", "lee"])

        #expect(review(request) == .loaded(PullRequestStatusMark(systemImage: "exclamationmark.bubble.fill", tint: .orange, hint: "Changes requested by you, lee")))
    }

    @Test func anApprovalIsGreen() {
        #expect(review(request(approvedBy: ["kim"])) == .loaded(PullRequestStatusMark(systemImage: "checkmark.seal.fill", tint: .green, hint: "Approved by kim")))
    }

    @Test func aRequestThatNeedsMyReviewIsIndigo() {
        let mark = review(request(author: "sam")).value

        #expect(mark?.systemImage == "eye.fill")
        #expect(mark?.tint == .indigo)
    }

    @Test func myRequestThatNeedsApprovalNamesTheReviewers() {
        let request = request(author: "me", detail: .notApproved, reviewers: ["kim"])

        #expect(review(request) == .loaded(PullRequestStatusMark(systemImage: "eye", tint: .secondary, hint: "Needs approval. Waiting for kim")))
    }

    @Test func aMergeStateTheHostStillComputesIsLoading() {
        let request = request(author: "me", detail: .other("checking"))

        #expect(review(request) == .loading(hint: "GitLab is still checking this merge request"))
    }

    @Test func noReviewYetAndADraftAreGreySeals() {
        #expect(review(request(author: "me")) == .loaded(PullRequestStatusMark(systemImage: "seal", tint: .secondary, hint: "No review yet")))
        #expect(review(request(author: "sam", isDraft: true)).value?.hint == "Draft: not ready for review")
        #expect(review(request(state: .merged)).value?.hint == "Nobody approved it")
    }

    // MARK: Conversation

    @Test func theConversationCountsCommentsAndOpenThreads() {
        let request = request(comments: 12, threadCount: 5, resolvedThreadCount: 2)

        #expect(PullRequestStatusMapper.conversation(for: request) == .loaded(PullRequestStatusConversation(commentCount: 12, openThreadCount: 3, openText: "3 open", hint: "12 comments, 3 of 5 threads open")))
    }

    @Test func zeroIsALoadedValue() {
        #expect(PullRequestStatusMapper.conversation(for: request()) == .loaded(PullRequestStatusConversation(commentCount: 0, openThreadCount: 0, openText: nil, hint: "No comments")))
    }

    @Test func aMergedRequestHasNoOpenThreads() {
        let request = request(state: .merged, comments: 1, threadCount: 2)

        #expect(PullRequestStatusMapper.conversation(for: request) == .loaded(PullRequestStatusConversation(commentCount: 1, openThreadCount: 0, openText: nil, hint: "1 comment, 2 threads resolved")))
    }

    // MARK: Age

    @Test(arguments: [
        (TimeInterval(-5), "now"),
        (30, "now"),
        (720, "12m"),
        (18_000, "5h"),
        (259_200, "3d"),
        (1_296_000, "2w"),
        (5_616_000, "2mo"),
        (69_120_000, "2y"),
    ])
    func theAgeIsShort(seconds: TimeInterval, text: String) {
        #expect(PullRequestStatusMapper.ageText(seconds: seconds) == text)
    }

    @Test func theAgeComesFromTheMergeOfAMergedRequest() {
        let merged = request(state: .merged, updatedAt: now, mergedAt: now.addingTimeInterval(-2 * 86_400))

        #expect(column(merged).ageText == "2d")
        #expect(column(request()).ageText == nil)
    }

    private func request(
        state: PullRequestState = .opened,
        author: String = "sam",
        isDraft: Bool = false,
        detail: MergeReadiness? = nil,
        comments: Int = 0,
        pipeline: PipelineInfo? = nil,
        approvedBy: [String] = [],
        reviewers: [String] = [],
        changesRequestedBy: [String] = [],
        updatedAt: Date? = nil,
        mergedAt: Date? = nil,
        threadCount: Int = 0,
        resolvedThreadCount: Int = 0
    ) -> PullRequestSummary {
        PullRequestSummaryFixture.request(
            iid: 7,
            source: "x",
            state: state,
            author: author,
            isDraft: isDraft,
            detail: detail,
            comments: comments,
            pipeline: pipeline,
            approvedBy: approvedBy,
            reviewers: reviewers,
            changesRequestedBy: changesRequestedBy,
            updatedAt: updatedAt,
            mergedAt: mergedAt,
            threadCount: threadCount,
            resolvedThreadCount: resolvedThreadCount
        )
    }

    private func job(_ status: CheckStatus) -> PipelineJob {
        PipelineJob(name: "build", stage: "test", webURL: nil, status: status)
    }

    private func context(onHold: [Int: [String]] = [:], jobs: [PipelineJob]? = nil) -> PullRequestRowContext {
        var context = PullRequestRowContext(username: "me", scope: .all, seenAt: nil, now: now, isMainCheckoutClean: true, ticket: .standard, words: .gitLab, staleDays: 14, hiddenFiles: [], watchedIDs: [], onHoldJobs: onHold)
        if let jobs {
            context.details = [7: PullRequestDetails(description: "", threads: [], jobs: jobs)]
        }
        return context
    }

    private func checks(_ request: PullRequestSummary, onHold: [Int: [String]] = [:], jobs: [PipelineJob]? = nil) -> PullRequestStatusCell<PullRequestStatusRing> {
        PullRequestStatusMapper.checks(for: request, context: context(onHold: onHold, jobs: jobs))
    }

    private func review(_ request: PullRequestSummary) -> PullRequestStatusCell<PullRequestStatusMark> {
        PullRequestStatusMapper.review(for: request, context: context())
    }

    private func column(_ request: PullRequestSummary) -> PullRequestStatusColumnModel {
        PullRequestStatusMapper.column(for: request, context: context())
    }
}
