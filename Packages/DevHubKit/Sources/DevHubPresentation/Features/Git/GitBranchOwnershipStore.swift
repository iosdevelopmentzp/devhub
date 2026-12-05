import Foundation
import Observation
import DevHubDomain

@MainActor
@Observable
final class GitBranchOwnershipStore {
    var scope: GitBranchScope {
        didSet {
            guard scope != oldValue else { return }
            store.set(scope.rawValue, forKey: scopeKey)
        }
    }
    var sort: GitBranchSort = .lastChange
    private(set) var emails: Set<String> = []
    private(set) var hasEmails = false
    private(set) var results: [String: Bool] = [:]
    private(set) var isChecking = false

    @ObservationIgnored private let repository: any GitRepository
    @ObservationIgnored private let codeHost: any CodeHostRepository
    @ObservationIgnored private let remote: any CodeHostLookup
    @ObservationIgnored private let checkout: any CheckoutContext
    @ObservationIgnored private let session: ProjectSession
    @ObservationIgnored private let activity: ActivityLog
    @ObservationIgnored private let store: any KeyValueStore
    @ObservationIgnored private let checkTask = RefreshTask()
    @ObservationIgnored private var subscription: SubscriptionToken?

    init(
        repository: any GitRepository,
        codeHost: any CodeHostRepository,
        remote: any CodeHostLookup,
        checkout: any CheckoutContext,
        session: ProjectSession,
        activity: ActivityLog,
        events: AppEvents,
        store: any KeyValueStore
    ) {
        self.repository = repository
        self.codeHost = codeHost
        self.remote = remote
        self.checkout = checkout
        self.session = session
        self.activity = activity
        self.store = store
        scope = Self.loadScope(store, project: session.selectedProjectID)
        subscription = events.subscribe { [weak self] event in
            guard let self else { return }
            switch event {
            case .projectChanged:
                checkTask.cancel()
                scope = Self.loadScope(store, project: session.selectedProjectID)
                emails = []
                hasEmails = false
                results = [:]
                isChecking = false
            case .configChanged:
                guard hasEmails else { return }
                Task { await self.loadEmails() }
            default:
                break
            }
        }
    }

    var baseRef: String {
        checkout.baseRef
    }

    func ownership(of tip: GitBranchTip?) -> GitBranchOwnership {
        guard hasEmails else { return .checking }
        guard let tip, BranchOwnershipPolicy.mayBeMine(tipEmail: tip.email, emails: emails) else { return .notMine }
        guard let isMine = results[key(tip.hash)] else { return .checking }
        return isMine ? .mine : .notMine
    }

    func check(_ tips: [GitBranchTip]) async {
        await checkTask.run { [weak self] in
            guard let self else { return }
            if hasEmails == false {
                await loadEmails()
            }
            try Task.checkCancellation()
            let base = baseRef
            let candidates = Set(tips.filter { BranchOwnershipPolicy.mayBeMine(tipEmail: $0.email, emails: emails) && results[key($0.hash)] == nil }.map(\.hash))
            isChecking = candidates.isEmpty == false
            guard candidates.isEmpty == false else { return }
            defer {
                if Task.isCancelled == false {
                    isChecking = false
                }
            }
            do {
                let authors = try await repository.branchAuthors(tips: candidates.sorted(), base: base, in: checkout.checkoutPath)
                try Task.checkCancellation()
                for hash in candidates {
                    results[key(hash, base: base)] = BranchOwnershipPolicy.isMine(authors[hash] ?? [], emails: emails)
                }
            } catch is CancellationError {
                return
            } catch {
                activity.log("Cannot read the authors of the branches", detail: error.localizedDescription, outcome: .failure)
            }
        }
    }

    private func loadEmails() async {
        let local = await repository.userEmail(in: checkout.checkoutPath)
        var account: [String] = []
        if let host = try? await remote.codeHost() {
            do {
                account = try await codeHost.accountEmails(repository: host)
            } catch {
                activity.log("Cannot read the emails of your \(remote.words.name) account", detail: error.localizedDescription, outcome: .failure)
            }
        }
        let loaded = BranchOwnershipPolicy.emails([local] + account + checkout.gitSettings.authorEmails)
        if loaded != emails {
            emails = loaded
            results = [:]
        }
        hasEmails = true
    }

    private func key(_ hash: String, base: String? = nil) -> String {
        "\(base ?? baseRef)#\(hash)"
    }

    private var scopeKey: String {
        Self.scopeKey(session.selectedProjectID)
    }

    private static func scopeKey(_ project: Project.ID) -> String {
        "git.branchScope.\(project)"
    }

    private static func loadScope(_ store: any KeyValueStore, project: Project.ID) -> GitBranchScope {
        store.string(forKey: scopeKey(project)).flatMap(GitBranchScope.init(rawValue:)) ?? .all
    }
}
