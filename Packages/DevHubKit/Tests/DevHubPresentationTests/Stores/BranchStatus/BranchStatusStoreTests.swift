import Foundation
import Testing
import DevHubDomain
import DevHubTestSupport
@testable import DevHubPresentation

@Suite struct BranchStatusStoreTests {
    private let harness = StoreHarness()
    private let remote = CodeHost.gitLabSample
    private let pipeline = PipelineInfo(status: .success, webURL: URL(string: "https://gitlab.example.com/team/app/-/pipelines/9"), updatedAt: nil)

    private var store: BranchStatusStore {
        harness.branchStatus
    }

    private var answer: PullRequestStatus {
        PullRequestStatus(
            pullRequest: PullRequestInfo(iid: 21, title: "ABC-5: Login", state: .opened, isDraft: false, webURL: nil, author: "sam", hasConflicts: false, detailedStatus: nil, targetBranch: "main"),
            pipeline: pipeline
        )
    }

    private var statusCalls: [SpyCodeHostRepository.Call] {
        harness.spies.codeHost.calls.filter {
            guard case .status = $0 else { return false }
            return true
        }
    }

    private func loadCheckouts(_ worktrees: [Worktree] = [WorktreeSample.main, WorktreeSample.feature]) async {
        harness.spies.git.webURLResult = remote.webURL
        harness.spies.worktrees.listResult = .success(worktrees)
        await harness.worktrees.refresh()
    }

    // MARK: Reading

    @Test func aReadAtStartAsksForTheRequestOfTheContextBranch() async {
        harness.spies.codeHost.statusResult = .success(answer)
        await loadCheckouts()

        await store.refreshIfStale()

        #expect(statusCalls == [.status(branch: "dev", repository: remote)])
        #expect(store.contextBranch == "dev")
        #expect(store.read(forBranch: "dev")?.status == answer)
        #expect(store.read(forBranch: "dev")?.isLoading == false)
    }

    @Test func theCheckoutListStartsTheReadWithoutTheGitTab() async throws {
        _ = store

        await loadCheckouts()

        try await waitUntil { statusCalls.count == 1 }
        #expect(harness.git.state == nil)
    }

    @Test func withoutCheckoutsNothingIsRead() async {
        await store.refreshIfStale()

        #expect(statusCalls.isEmpty)
        #expect(store.context == .unknown(branch: nil))
    }

    @Test func aFreshReadIsKeptForNinetySeconds() async {
        await loadCheckouts()
        await store.refreshIfStale()

        harness.clock += 90
        await store.refreshIfStale()
        #expect(statusCalls.count == 1)

        harness.clock += 1
        await store.refreshIfStale()
        #expect(statusCalls.count == 2)
    }

    @Test func atMostThreeBranchesAreKeptAndTheContextStays() async {
        await loadCheckouts()
        await store.refreshIfStale()

        for branch in ["feature/a", "feature/b", "feature/c"] {
            harness.clock += 1
            await store.refresh(branch: branch)
        }

        #expect(Set(store.reads.keys) == ["dev", "feature/b", "feature/c"])
    }

    @Test func aRefreshRequestForPullRequestsReadsAgain() async throws {
        await loadCheckouts()
        await store.refreshIfStale()

        harness.events.post(.refreshRequested(.pullRequests))

        try await waitUntil { statusCalls.count == 2 }
    }

    // MARK: Merge

    @Test func aPullRequestChangeMergesTheListRowWithoutAHostCall() async throws {
        await loadCheckouts()
        await store.refreshIfStale()
        #expect(store.context.request == .none)
        let row = PullRequestSummaryFixture.request(iid: 21, source: "dev", state: .opened, approvedBy: ["kim"])
        harness.spies.codeHost.openRequestsResult = .success(PullRequestList(username: "me", requests: [row], totalCount: 1))
        await harness.openPullRequests.refresh()

        harness.clock += 10
        harness.events.post(.pullRequestsChanged)
        await harness.settle()

        #expect(statusCalls.count == 1)
        guard case .value(let request) = store.context.request else {
            Issue.record("Expected the row, got \(store.context.request)")
            return
        }
        #expect(request.number == 21)
        #expect(request.approvals == 1)
    }

    @Test func aChecksChangeKeepsAFreshAnswerAndMakesNoHostCall() async {
        await loadCheckouts()
        await store.refreshIfStale()

        harness.events.post(.pullRequestChecksChanged(iid: 21))
        await harness.settle()

        #expect(statusCalls.count == 1)
        #expect(store.rowsReadAt == nil)
    }

    @Test func aStaleAnswerIsReadAgainAfterAPullRequestChange() async throws {
        await loadCheckouts()
        await store.refreshIfStale()
        harness.clock += 91

        harness.events.post(.pullRequestsChanged)

        try await waitUntil { statusCalls.count == 2 }
        #expect(store.rowsReadAt == Date(timeIntervalSince1970: 1_800_000_091))
    }

    // MARK: Failures

    @Test func aFailedHostCallIsFailedNotNone() async {
        harness.spies.codeHost.statusResult = .failure(PullRequestError.notLoggedIn(tool: "glab", host: "gitlab.example.com"))
        await loadCheckouts()

        await store.refreshIfStale()

        #expect(store.context.request == .failed(.notLoggedIn(tool: "glab", host: "gitlab.example.com")))
        #expect(store.read(forBranch: "dev")?.failure == .notLoggedIn(tool: "glab", host: "gitlab.example.com"))
        #expect(store.context.checks == .unknown)
    }

    @Test func anyOtherErrorBecomesACommandError() async {
        let failure = TestError.scripted("boom")
        harness.spies.codeHost.statusResult = .failure(failure)
        await loadCheckouts()

        await store.refreshIfStale()

        #expect(store.read(forBranch: "dev")?.failure == .command(failure.localizedDescription))
    }

    @Test func aRemoteWithoutAWebAddressIsFailed() async {
        await loadCheckouts()
        harness.spies.git.webURLResult = nil

        await store.refreshIfStale()

        #expect(statusCalls.isEmpty)
        #expect(store.context.request == .failed(.noCodeHost))
    }

    @Test func aProjectChangeForgetsEveryRead() async {
        await loadCheckouts()
        await store.refreshIfStale()

        harness.events.post(.projectChanged)

        #expect(store.reads.isEmpty)
        #expect(store.rowsReadAt == nil)
    }

    // MARK: Status

    @Test func theContextStatusJoinsLocalFactsTheRequestAndTheChecks() async {
        var main = WorktreeSample.main
        main.changedFiles = 2
        main.aheadOfBase = 3
        main.behindBase = 1
        harness.spies.codeHost.statusResult = .success(answer)
        await loadCheckouts([main])

        await store.refreshIfStale()

        let status = store.context
        #expect(status.branch == "dev")
        #expect(status.checkout == BranchStatus.Checkout(path: main.path, kind: .main))
        #expect(status.local?.changedFiles == 2)
        #expect(status.local?.aheadOfBase == 3)
        #expect(status.local?.behindBase == 1)
        #expect(status.requestReadAt == harness.clock)
        #expect(status.checks == .value(BranchStatus.Checks(status: .success, failedCount: nil, webURL: pipeline.webURL, source: .branch)))
        guard case .value(let request) = status.request else {
            Issue.record("Expected a request, got \(status.request)")
            return
        }
        #expect(request.number == 21)
    }

    @Test func aDetachedCheckoutHasNoRequestAndNoHostCall() async {
        var main = WorktreeSample.main
        main.branch = nil
        await loadCheckouts([main])

        await store.refreshIfStale()

        #expect(statusCalls.isEmpty)
        #expect(store.context.request == .none)
        #expect(store.context.checks == .none)
        #expect(store.context.local?.head == main.head)
    }

    @Test func aBranchWithoutACheckoutHasNoLocalFacts() async {
        await loadCheckouts()

        let status = store.status(forBranch: "feature/other")

        #expect(status.local == nil)
        #expect(status.checkout == nil)
        #expect(status.request == .unknown)
    }

    @Test func aBranchWithACheckoutHasItsLocalFacts() async {
        await loadCheckouts()

        let status = store.status(forBranch: WorktreeSample.feature.branch ?? "")

        #expect(status.checkout?.path == WorktreeSample.feature.path)
        #expect(status.local?.changedFiles == 0)
    }
}
