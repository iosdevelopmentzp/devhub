import Foundation
import Observation
import DevHubDomain
import DevHubUI

@MainActor
@Observable
final class ProjectDependenciesStore {
    private(set) var isReading = false
    private(set) var hasRead = false
    private(set) var hasFiles = false
    private(set) var countText = ""
    private(set) var managers: [ProjectDependencyManagerFilter] = []
    private(set) var sections: [ProjectDependencySectionModel] = []
    private(set) var findings: [ProjectDependencyFindingModel] = []
    private(set) var details: ProjectDependencyDetailsModel?
    private(set) var mode = ProjectDependencyViewMode.tree
    private(set) var manager = ProjectDependencyManagerFilter.all
    private(set) var selectedRowID: String?
    private(set) var query = ""

    @ObservationIgnored private let repository: any ProjectDependencyRepository
    @ObservationIgnored private let checkout: any CheckoutContext
    @ObservationIgnored private let config: ConfigStore
    @ObservationIgnored private let activity: ActivityLog
    @ObservationIgnored private let refreshTask = RefreshTask()
    @ObservationIgnored private var report: ProjectDependencyReport?
    @ObservationIgnored private var expanded: Set<String> = []
    @ObservationIgnored private var isVisible = false
    @ObservationIgnored private var isStale = false
    @ObservationIgnored private var loggedFiles: Set<String> = []
    @ObservationIgnored private var subscription: SubscriptionToken?

    init(repository: any ProjectDependencyRepository, checkout: any CheckoutContext, config: ConfigStore, activity: ActivityLog, events: AppEvents) {
        self.repository = repository
        self.checkout = checkout
        self.config = config
        self.activity = activity
        subscription = events.subscribe { [weak self] event in
            guard let self else { return }
            switch event {
            case .projectChanged, .checkoutChanged:
                forgetPlace()
                checkoutDidChange()
            case .branchesChanged, .configChanged:
                checkoutDidChange()
            default:
                break
            }
        }
    }

    var isEmpty: Bool {
        hasRead && hasFiles == false
    }

    var hasNoMatch: Bool {
        hasRead && hasFiles && sections.isEmpty && query.trimmingCharacters(in: .whitespaces).isEmpty == false
    }

    // MARK: - Read

    func appear() async {
        isVisible = true
        guard hasRead == false || isStale else { return }
        await refresh()
    }

    func disappear() {
        isVisible = false
    }

    func refresh() async {
        await refreshTask.run { [weak self] in
            guard let self else { return }
            isReading = true
            isStale = false
            let snapshot = await repository.snapshot(checkout: checkout.checkoutPath, container: config.config.xcode?.container)
            try Task.checkCancellation()
            let report = await Self.report(snapshot)
            try Task.checkCancellation()
            logUnreadable(snapshot.unreadableFiles)
            apply(report)
            isReading = false
        }
    }

    // MARK: - View state

    func setMode(_ mode: ProjectDependencyViewMode) {
        guard mode != self.mode else { return }
        self.mode = mode
        rebuildRows()
    }

    func setManager(_ manager: ProjectDependencyManagerFilter) {
        guard manager != self.manager else { return }
        self.manager = manager
        rebuildRows()
    }

    func setQuery(_ query: String) {
        guard query != self.query else { return }
        self.query = query
        rebuildRows()
    }

    func toggle(_ rowID: String) {
        if expanded.contains(rowID) {
            expanded = expanded.filter { $0 != rowID && $0.hasPrefix(rowID + ProjectDependencyRowMapper.rowIDSeparator) == false }
        } else {
            expanded.insert(rowID)
        }
        rebuildRows()
    }

    func select(_ rowID: String) {
        selectedRowID = selectedRowID == rowID ? nil : rowID
        rebuildRows()
        rebuildDetails()
    }

    func select(dependencyID: String) {
        guard let report else { return }
        let path = report.paths[dependencyID]?.first ?? []
        if mode == .tree, path.count > 1 {
            for length in 1..<path.count {
                expanded.insert(path.prefix(length).joined(separator: ProjectDependencyRowMapper.rowIDSeparator))
            }
        }
        rebuildRows()
        let rows = sections.flatMap(\.rows).filter { $0.dependencyID == dependencyID }
        let preferred = path.joined(separator: ProjectDependencyRowMapper.rowIDSeparator)
        selectedRowID = rows.first { $0.id == preferred }?.id ?? rows.first?.id
        rebuildRows()
        rebuildDetails()
    }

    // MARK: - Helpers

    @concurrent
    nonisolated private static func report(_ snapshot: ProjectDependencySnapshot) async -> ProjectDependencyReport {
        ProjectDependencyGraphPolicy.report(snapshot)
    }

    private func apply(_ report: ProjectDependencyReport) {
        self.report = report
        hasRead = true
        hasFiles = report.snapshot.isEmpty == false
        let dependencies = report.graph.dependencies
        countText = ProjectDependencyText.counts(total: dependencies.count, direct: dependencies.filter { $0.relation == .direct }.count)
        let present = Set(dependencies.map(\.manager))
        managers = present.count > 1 ? ProjectDependencyManagerFilter.allCases : []
        if managers.isEmpty {
            manager = .all
        }
        let models = ProjectDependencyFindingMapper.models(report.findings, checkout: report.snapshot.checkout)
        if models != findings {
            findings = models
        }
        rebuildRows()
        rebuildDetails()
    }

    private func rebuildRows() {
        guard let report else { return }
        let models = ProjectDependencyRowMapper.sections(report: report, mode: mode, manager: manager, query: query, expanded: expanded, selectedID: selectedRowID)
        guard models != sections else { return }
        sections = models
    }

    private func rebuildDetails() {
        let dependencyID = selectedRowID.flatMap { id in sections.lazy.flatMap(\.rows).first { $0.id == id }?.dependencyID }
        let model = dependencyID.flatMap { id in report.flatMap { ProjectDependencyDetailsMapper.model(for: id, report: $0) } }
        guard model != details else { return }
        details = model
    }

    private func forgetPlace() {
        expanded = []
        selectedRowID = nil
        details = nil
    }

    private func checkoutDidChange() {
        guard isVisible else {
            isStale = true
            return
        }
        Task { await refresh() }
    }

    private func logUnreadable(_ files: [String]) {
        for file in files where loggedFiles.contains(file) == false {
            loggedFiles.insert(file)
            activity.log("Cannot read a dependency file", detail: file, outcome: .failure)
        }
    }
}
