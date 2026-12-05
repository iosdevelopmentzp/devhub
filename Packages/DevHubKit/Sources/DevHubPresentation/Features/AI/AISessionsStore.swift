import Foundation
import Observation
import DevHubDomain
import DevHubUI

@MainActor
@Observable
final class AISessionsStore {
    enum Scope: String, CaseIterable, Identifiable {
        case project = "This project"
        case all = "All"

        var id: String { rawValue }
    }

    enum ProviderFilter: String, CaseIterable, Identifiable {
        case copilot
        case claude
        case both

        var id: String { rawValue }

        func includes(_ provider: AIProvider) -> Bool {
            switch self {
            case .copilot: provider == .copilot
            case .claude: provider == .claude
            case .both: true
            }
        }
    }

    private(set) var sessions: [AISession] = []
    private(set) var isLoading = false
    private(set) var hasLoaded = false
    private(set) var favoriteIDs: Set<AISession.ID>
    var scope: Scope {
        didSet {
            guard scope != oldValue else { return }
            store.set(scope.rawValue, forKey: Self.scopeKey)
        }
    }

    var providerFilter: ProviderFilter {
        didSet {
            guard providerFilter != oldValue else { return }
            store.set(providerFilter.rawValue, forKey: Self.providerKey)
        }
    }

    @ObservationIgnored private let repository: AISessionRepository
    @ObservationIgnored private let session: ProjectSession
    @ObservationIgnored private let worktrees: any WorktreeLookup
    @ObservationIgnored private let store: any KeyValueStore
    @ObservationIgnored private let refreshTask = RefreshTask()
    @ObservationIgnored private var activityLookup: (any AIActivityLookup)?
    @ObservationIgnored private var listMemo: (key: ListKey, list: AIActivitySessionList)?

    private static let scopeKey = "claude.scope"
    private static let providerKey = "ai.provider"
    private static let favoritesKey = "ai.favorites"

    init(repository: AISessionRepository, session: ProjectSession, worktrees: any WorktreeLookup, store: any KeyValueStore) {
        self.repository = repository
        self.session = session
        self.worktrees = worktrees
        self.store = store
        let stored = store.string(forKey: Self.scopeKey)
        scope = stored.flatMap(Scope.init(rawValue:)) ?? .project
        providerFilter = store.string(forKey: Self.providerKey).flatMap(ProviderFilter.init(rawValue:)) ?? .both
        favoriteIDs = Set(store.strings(forKey: Self.favoritesKey) ?? [])
    }

    var activities: [AIActivity] {
        activityLookup?.activities ?? []
    }

    var scoped: [AISession] {
        scoped(roots: projectRoots)
    }

    var list: AIActivitySessionList {
        let key = ListKey(
            sessions: sessions,
            activities: activities,
            favorites: favoriteIDs,
            scope: scope,
            providerFilter: providerFilter,
            roots: projectRoots,
            search: session.searchText
        )
        if let listMemo, listMemo.key == key {
            return listMemo.list
        }
        let scoped = scoped(roots: key.roots)
        let visible = scoped.filter { session.matchesSearch($0.title, $0.cwd, $0.gitBranch ?? "", $0.lastPrompt ?? "", AISessionRowMapper.title(for: $0.provider)) }
        let list = AIActivitySessionListMapper.list(scoped: scoped, visible: visible, favorites: favoriteIDs, activities: key.activities)
        listMemo = (key, list)
        return list
    }

    func connect(activity: any AIActivityLookup) {
        activityLookup = activity
    }

    func toggleFavorite(_ id: AISession.ID) {
        if favoriteIDs.remove(id) == nil {
            favoriteIDs.insert(id)
        }
        store.set(favoriteIDs.sorted(), forKey: Self.favoritesKey)
    }

    func refresh() async {
        await refreshTask.run { [weak self] in
            guard let self else { return }
            isLoading = true
            let loaded = await repository.sessions()
            try Task.checkCancellation()
            sessions = loaded
            isLoading = false
            hasLoaded = true
        }
    }

    private var projectRoots: [String] {
        guard scope == .project else { return [] }
        return ([session.selectedProject.path] + worktrees.worktrees.map(\.path)).map { ProjectPath($0).expanded }
    }

    private func scoped(roots: [String]) -> [AISession] {
        let live = AIActivitySessionMapper.missingSessions(from: activities, known: sessions)
        let filtered = (sessions + live).filter { providerFilter.includes($0.provider) }
        guard scope == .project else { return filtered }
        return filtered.filter { session in
            favoriteIDs.contains(session.id) || roots.contains { session.cwd == $0 || session.cwd.hasPrefix($0 + "/") }
        }
    }

    private struct ListKey: Equatable {
        let sessions: [AISession]
        let activities: [AIActivity]
        let favorites: Set<AISession.ID>
        let scope: Scope
        let providerFilter: ProviderFilter
        let roots: [String]
        let search: String
    }
}
