import Foundation
import Observation
import DevHubDomain
import DevHubUI

@MainActor
@Observable
final class WorkContext: CheckoutContext {
    private(set) var activePath: String?

    @ObservationIgnored private let session: ProjectSession
    @ObservationIgnored private let worktrees: any WorktreeLookup
    @ObservationIgnored private let remote: any CodeHostLookup
    @ObservationIgnored private let activity: ActivityLog
    @ObservationIgnored private let events: AppEvents
    @ObservationIgnored private let store: any KeyValueStore
    @ObservationIgnored private var subscription: SubscriptionToken?

    init(
        session: ProjectSession,
        worktrees: any WorktreeLookup,
        remote: any CodeHostLookup,
        activity: ActivityLog,
        events: AppEvents,
        store: any KeyValueStore
    ) {
        self.session = session
        self.worktrees = worktrees
        self.remote = remote
        self.activity = activity
        self.events = events
        self.store = store
        activePath = store.string(forKey: Self.key(for: session.selectedProjectID))
        subscription = events.subscribe { [weak self] event in
            guard let self else { return }
            switch event {
            case .projectChanged:
                activePath = store.string(forKey: Self.key(for: session.selectedProjectID))
            case .worktreesChanged:
                returnToMainIfGone()
            default:
                break
            }
        }
    }

    static func key(for projectID: Project.ID) -> String {
        "\(PreferenceKeys.contextCheckout)\(projectID)"
    }

    var checkoutPath: String {
        activePath ?? worktrees.mainCheckoutPath
    }

    var worktree: Worktree? {
        worktrees.worktree(atPath: checkoutPath)
    }

    var isMainCheckout: Bool {
        activePath == nil
    }

    var currentBranch: String? {
        worktree?.branch
    }

    var currentUpstream: String? {
        worktree?.upstream
    }

    var baseRef: String {
        worktrees.baseBranch
    }

    var baseName: String {
        BranchName(baseRef, remote: gitSettings.remote).local
    }

    var gitSettings: GitSettings {
        worktrees.gitSettings
    }

    var webURL: URL? {
        remote.current?.webURL
    }

    var isClean: Bool? {
        worktree.flatMap { BranchStatusPolicy.local(of: $0).changedFiles }.map { $0 == 0 }
    }

    func makeActive(_ path: String) {
        let target = path == worktrees.mainCheckoutPath ? nil : path
        guard target != activePath else { return }
        activePath = target
        store.set(target, forKey: Self.key(for: session.selectedProjectID))
        events.post(.checkoutChanged)
    }

    func makeMainActive() {
        makeActive(worktrees.mainCheckoutPath)
    }

    private func returnToMainIfGone() {
        guard let activePath, worktrees.worktrees.isEmpty == false else { return }
        let active = worktrees.worktree(atPath: activePath)
        guard active == nil || active?.isMissing == true else { return }
        let name = active?.displayName ?? (activePath as NSString).lastPathComponent
        makeMainActive()
        activity.log("Back to the main checkout", detail: "The active worktree \(name) is gone", outcome: .info)
    }
}
