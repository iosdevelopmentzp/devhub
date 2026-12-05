import Foundation
import DevHubDomain
import DevHubUI

enum ProjectDependencyRowMapper {
    static let rowIDSeparator = ">"

    static func sections(
        report: ProjectDependencyReport,
        mode: ProjectDependencyViewMode,
        manager filter: ProjectDependencyManagerFilter,
        query: String,
        expanded: Set<String>,
        selectedID: String?
    ) -> [ProjectDependencySectionModel] {
        let context = Context(report: report, query: query, expanded: expanded, selectedID: selectedID)
        let managers = ProjectDependencyManager.allCases.filter { manager in
            filter.includes(manager) && report.graph.dependencies.contains { $0.manager == manager }
        }
        if mode == .list {
            let rows = report.graph.dependencies
                .filter { filter.includes($0.manager) && context.matches($0) }
                .sorted(by: byName)
                .map { context.row($0, rowID: $0.id, depth: 0, isExpandable: false, isExpanded: false, usedBy: usedBy($0.id, report: report)) }
            return rows.isEmpty ? [] : [ProjectDependencySectionModel(id: "list", title: nil, detail: nil, rows: rows)]
        }
        return managers.flatMap { manager in
            sections(for: manager, context: context, showsManager: managers.count > 1)
        }
    }

    static func usedBy(_ id: String, report: ProjectDependencyReport) -> String? {
        guard let dependency = report.graph.dependency(id), dependency.relation != .unknown else { return nil }
        guard let path = report.paths[id]?.first else { return nil }
        guard path.count > 1 else { return "used by the project" }
        let names = path.dropLast().compactMap { report.graph.dependency($0)?.name }
        return "used by " + names.joined(separator: " › ")
    }

    static func pathText(_ path: [String], report: ProjectDependencyReport) -> String {
        ([ProjectDependencyText.projectName] + path.compactMap { report.graph.dependency($0)?.name }).joined(separator: " › ")
    }

    static func matches(_ dependency: ProjectDependency, query: String) -> Bool {
        let words = query.lowercased().split(whereSeparator: \.isWhitespace)
        guard words.isEmpty == false else { return true }
        let text = [dependency.name, dependency.version ?? "", ProjectDependencyText.source(of: dependency)].joined(separator: " ").lowercased()
        return words.allSatisfy { text.contains($0) }
    }

    // MARK: - Sections

    private static func sections(for manager: ProjectDependencyManager, context: Context, showsManager: Bool) -> [ProjectDependencySectionModel] {
        let dependencies = context.report.graph.dependencies.filter { $0.manager == manager }
        let roots = dependencies.filter { $0.relation == .direct }.sorted(by: byName)
        let managerTitle = ProjectDependencyText.managerTitle(manager)
        if context.report.graph.linksKnown.contains(manager), roots.isEmpty == false {
            var rows: [ProjectDependencyRowModel] = []
            for root in roots where context.isOnTheWayToAMatch(root.id) {
                context.appendTree(root.id, path: [], into: &rows)
            }
            guard rows.isEmpty == false else { return [] }
            return [ProjectDependencySectionModel(id: manager.rawValue, title: showsManager ? managerTitle : nil, detail: "\(dependencies.count)", rows: rows)]
        }
        let groups: [(ProjectDependencyRelation, String)] = [(.direct, "Direct"), (.transitive, "Transitive"), (.unknown, "Direct or transitive: not known")]
        return groups.compactMap { relation, title in
            let rows = dependencies
                .filter { $0.relation == relation && context.matches($0) }
                .sorted(by: byName)
                .map { context.row($0, rowID: $0.id, depth: 0, isExpandable: false, isExpanded: false, usedBy: nil) }
            guard rows.isEmpty == false else { return nil }
            return ProjectDependencySectionModel(id: "\(manager.rawValue).\(relation)", title: showsManager ? "\(managerTitle) · \(title)" : title, detail: "\(rows.count)", rows: rows)
        }
    }

    private static func byName(_ lhs: ProjectDependency, _ rhs: ProjectDependency) -> Bool {
        lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending
    }

    // MARK: - Context

    private struct Context {
        let report: ProjectDependencyReport
        let query: String
        let expanded: Set<String>
        let selectedID: String?
        let byID: [String: ProjectDependency]
        let tags: [String: TagModel]
        let matched: Set<String>?

        init(report: ProjectDependencyReport, query: String, expanded: Set<String>, selectedID: String?) {
            self.report = report
            self.query = query
            self.expanded = expanded
            self.selectedID = selectedID
            byID = Dictionary(report.graph.dependencies.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
            var tags: [String: TagModel] = [:]
            for finding in report.findings {
                for id in finding.dependencyIDs where tags[id] == nil {
                    tags[id] = ProjectDependencyFindingMapper.tag(for: finding, dependencyID: id)
                }
            }
            self.tags = tags
            matched = Self.matchedWithAncestors(report: report, query: query)
        }

        func matches(_ dependency: ProjectDependency) -> Bool {
            ProjectDependencyRowMapper.matches(dependency, query: query)
        }

        func isOnTheWayToAMatch(_ id: String) -> Bool {
            matched?.contains(id) ?? true
        }

        func appendTree(_ id: String, path: [String], into rows: inout [ProjectDependencyRowModel]) {
            guard let dependency = byID[id] else { return }
            let rowID = (path + [id]).joined(separator: ProjectDependencyRowMapper.rowIDSeparator)
            let children = (report.graph.needs[id] ?? []).filter { path.contains($0) == false && $0 != id }
                .compactMap { byID[$0] }
                .sorted(by: ProjectDependencyRowMapper.byName)
                .map(\.id)
            let openedByHand = expanded.contains(rowID)
            let onTheWay = matched.map { set in children.filter { set.contains($0) } } ?? []
            let isExpanded = openedByHand || onTheWay.isEmpty == false
            rows.append(row(dependency, rowID: rowID, depth: path.count, isExpandable: children.isEmpty == false, isExpanded: isExpanded, usedBy: nil))
            guard isExpanded else { return }
            for child in openedByHand ? children : onTheWay {
                appendTree(child, path: path + [id], into: &rows)
            }
        }

        func row(_ dependency: ProjectDependency, rowID: String, depth: Int, isExpandable: Bool, isExpanded: Bool, usedBy: String?) -> ProjectDependencyRowModel {
            let version = ProjectDependencyText.version(of: dependency)
            let address: String? = if case .git(let address) = dependency.source { address } else { nil }
            return ProjectDependencyRowModel(
                id: rowID,
                dependencyID: dependency.id,
                depth: depth,
                name: dependency.name,
                version: version,
                relation: ProjectDependencyText.relationTag(dependency.relation),
                source: ProjectDependencyText.source(of: dependency),
                sourceHint: ProjectDependencyText.sourceHint(of: dependency),
                attention: tags[dependency.id],
                alsoUnder: alsoUnder(dependency),
                usedBy: usedBy,
                isExpandable: isExpandable,
                isExpanded: isExpanded,
                isSelected: selectedID == rowID,
                nameAndVersion: "\(dependency.name) \(version)",
                address: address,
                repositoryURL: address.flatMap(ProjectDependencyAddressPolicy.webURL(of:)),
                finderPath: finderPath(dependency)
            )
        }

        private func alsoUnder(_ dependency: ProjectDependency) -> TagModel? {
            let parents = (report.parents[dependency.id] ?? []).compactMap { byID[$0]?.name }.sorted { $0.localizedStandardCompare($1) == .orderedAscending }
            let places = parents + (dependency.relation == .direct ? [ProjectDependencyText.projectName.lowercased()] : [])
            guard places.count > 1 else { return nil }
            return TagModel("also under \(places.count - 1)", tint: .secondary, hint: "Needed by: " + places.joined(separator: ", "))
        }

        private func finderPath(_ dependency: ProjectDependency) -> String? {
            if let checkout = dependency.checkoutPath {
                return checkout
            }
            guard case .localPath(let path) = dependency.source, report.snapshot.missingLocalPaths.contains(path) == false else { return nil }
            guard path.hasPrefix("/") == false else { return path }
            let base = dependency.files.first.map { ($0 as NSString).deletingLastPathComponent } ?? report.snapshot.checkout
            return URL(fileURLWithPath: base).appendingPathComponent(path).standardizedFileURL.path
        }

        private static func matchedWithAncestors(report: ProjectDependencyReport, query: String) -> Set<String>? {
            guard query.trimmingCharacters(in: .whitespaces).isEmpty == false else { return nil }
            var result = Set(report.graph.dependencies.filter { ProjectDependencyRowMapper.matches($0, query: query) }.map(\.id))
            var queue = Array(result)
            while let id = queue.popLast() {
                for parent in report.parents[id] ?? [] where result.contains(parent) == false {
                    result.insert(parent)
                    queue.append(parent)
                }
            }
            return result
        }
    }
}
