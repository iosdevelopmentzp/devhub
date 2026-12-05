import Foundation
import Observation
import DevHubDomain
import DevHubUI

@MainActor
@Observable
final class BranchStatusStore {
    private(set) var reads: [String: BranchRequestRead] = [:]
    private(set) var rowsReadAt: Date?

    @ObservationIgnored private let repository: any CodeHostRepository
    @ObservationIgnored private let remote: any CodeHostLookup
    @ObservationIgnored private let worktrees: any WorktreeLookup
    @ObservationIgnored private let openRequests: any OpenRequestsLookup
    @ObservationIgnored private let checkout: any CheckoutContext
    @ObservationIgnored private let ciRuns: any CIBranchRunsLookup
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private var refreshTasks: [String: RefreshTask] = [:]
    @ObservationIgnored private var subscription: SubscriptionToken?

    static let staleAfter: TimeInterval = 90
    static let keyLimit = 3

    init(
        repository: any CodeHostRepository,
        remote: any CodeHostLookup,
        worktrees: any WorktreeLookup,
        openRequests: any OpenRequestsLookup,
        checkout: any CheckoutContext,
        ciRuns: any CIBranchRunsLookup,
        events: AppEvents,
        now: @escaping () -> Date
    ) {
        self.repository = repository
        self.remote = remote
        self.worktrees = worktrees
        self.openRequests = openRequests
        self.checkout = checkout
        self.ciRuns = ciRuns
        self.now = now
        subscription = events.subscribe { [weak self] event in
            guard let self else { return }
            switch event {
            case .projectChanged:
                reset()
            case .worktreesChanged, .checkoutChanged:
                Task { await self.refreshIfStale() }
            case .pullRequestsChanged:
                rowsReadAt = now()
                Task { await self.refreshIfStale() }
            case .pullRequestChecksChanged:
                Task { await self.refreshIfStale() }
            case .refreshRequested(.pullRequests):
                Task { await self.refresh() }
            default:
                break
            }
        }
    }

    var contextPath: String {
        checkout.checkoutPath
    }

    var contextBranch: String? {
        worktrees.worktree(atPath: contextPath)?.branch
    }

    var keyBranches: [String] {
        contextBranch.map { [$0] } ?? []
    }

    var context: BranchStatus {
        status(ofCheckout: contextPath)
    }

    func status(ofCheckout path: String) -> BranchStatus {
        guard let worktree = worktrees.worktree(atPath: path) else { return .unknown(branch: nil) }
        return status(branch: worktree.branch, worktree: worktree)
    }

    func status(forBranch branch: String) -> BranchStatus {
        let worktree = worktrees.checkoutPath(forBranch: branch).flatMap(worktrees.worktree(atPath:))
        return status(branch: branch, worktree: worktree)
    }

    func read(forBranch branch: String?) -> BranchRequestRead? {
        branch.flatMap { reads[$0] }
    }

    // MARK: Reading

    func refreshIfStale() async {
        for branch in keyBranches {
            await refreshIfStale(branch: branch)
        }
    }

    func refresh() async {
        for branch in keyBranches {
            await refresh(branch: branch)
        }
    }

    func refreshIfStale(branch: String?) async {
        guard let branch, isStale(branch) else { return }
        await refresh(branch: branch)
    }

    func refresh(branch: String?) async {
        guard let branch else { return }
        let task = refreshTasks[branch] ?? RefreshTask()
        refreshTasks[branch] = task
        await task.run { [weak self] in
            guard let self else { return }
            markLoading(branch)
            do {
                let host = try await remote.codeHost()
                let status = try await repository.status(branch: branch, repository: host)
                try Task.checkCancellation()
                insert(BranchRequestRead(status: status, failure: nil, isLoading: false, readAt: now()), for: branch)
            } catch let failure as PullRequestError {
                try Task.checkCancellation()
                insert(BranchRequestRead(status: nil, failure: failure, isLoading: false, readAt: now()), for: branch)
            } catch is CancellationError {
                return
            } catch {
                try Task.checkCancellation()
                insert(BranchRequestRead(status: nil, failure: .command(error.localizedDescription), isLoading: false, readAt: now()), for: branch)
            }
        }
    }

    // MARK: Status

    private func status(branch: String?, worktree: Worktree?) -> BranchStatus {
        let local = worktree.map(BranchStatusPolicy.local(of:))
        let checkout = worktree.map { BranchStatus.Checkout(path: $0.path, kind: $0.kind) }
        guard let branch else {
            return BranchStatus(branch: nil, checkout: checkout, local: local, request: .none, checks: .none, localReadAt: nil, requestReadAt: nil)
        }
        let read = reads[branch]
        let row = openRequests.requests.first { $0.sourceBranch == branch }
        let circleCI = ciRuns.loadedBranch == branch ? ciRuns.run : nil
        return BranchStatus(
            branch: branch,
            checkout: checkout,
            local: local,
            request: BranchStatusPolicy.request(read: read, row: row, rowsReadAt: rowsReadAt),
            checks: BranchStatusPolicy.checks(
                requestPipeline: BranchStatusPolicy.requestPipeline(read: read, row: row),
                branchPipeline: read?.status?.pipeline,
                circleCI: circleCI,
                circleCIFailedCount: circleCI.map { _ in ciRuns.workflows.filter { $0.status == .failed }.count },
                isComplete: read?.status != nil && (ciRuns.isAvailable == false || ciRuns.loadedBranch == branch)
            ),
            localReadAt: nil,
            requestReadAt: read?.readAt
        )
    }

    private func isStale(_ branch: String) -> Bool {
        guard let read = reads[branch] else { return true }
        guard read.isLoading == false else { return false }
        guard let readAt = read.readAt else { return true }
        return now().timeIntervalSince(readAt) > Self.staleAfter
    }

    private func markLoading(_ branch: String) {
        var read = reads[branch] ?? .loading
        read.isLoading = true
        insert(read, for: branch)
    }

    private func insert(_ read: BranchRequestRead, for branch: String) {
        reads[branch] = read
        let keys = Set(keyBranches + [branch])
        let others = reads.filter { keys.contains($0.key) == false }.sorted { ($0.value.readAt ?? .distantFuture) < ($1.value.readAt ?? .distantFuture) }
        for (key, _) in others.prefix(max(reads.count - Self.keyLimit, 0)) {
            reads[key] = nil
            refreshTasks[key]?.cancel()
            refreshTasks[key] = nil
        }
    }

    private func reset() {
        refreshTasks.values.forEach { $0.cancel() }
        refreshTasks = [:]
        reads = [:]
        rowsReadAt = nil
    }
}
