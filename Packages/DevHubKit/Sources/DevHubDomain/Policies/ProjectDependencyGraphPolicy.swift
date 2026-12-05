import Foundation

package enum ProjectDependencyGraphPolicy {
    package static let pathLimit = 20
    private static let walkBudget = 5_000

    package static func graph(_ snapshot: ProjectDependencySnapshot) -> ProjectDependencyGraph {
        let swift = swiftPackages(snapshot)
        let pods = cocoaPods(snapshot)
        return ProjectDependencyGraph(
            dependencies: swift.dependencies + pods.dependencies,
            needs: swift.needs.merging(pods.needs) { first, _ in first },
            linksKnown: swift.linksKnown.union(pods.linksKnown)
        )
    }

    package static func report(_ snapshot: ProjectDependencySnapshot) -> ProjectDependencyReport {
        let graph = graph(snapshot)
        let parents = parents(in: graph)
        let relations = relations(in: graph)
        let allPaths = Dictionary(graph.dependencies.map { ($0.id, walk(to: $0.id, parents: parents, relations: relations, limit: pathLimit)) }, uniquingKeysWith: { first, _ in first })
        return ProjectDependencyReport(
            snapshot: snapshot,
            graph: graph,
            findings: ProjectDependencyFindingPolicy.findings(snapshot, graph: graph),
            parents: parents,
            paths: allPaths
        )
    }

    package static func parents(in graph: ProjectDependencyGraph) -> [String: [String]] {
        var parents: [String: [String]] = [:]
        for dependency in graph.dependencies {
            for child in graph.needs[dependency.id] ?? [] where parents[child, default: []].contains(dependency.id) == false {
                parents[child, default: []].append(dependency.id)
            }
        }
        return parents
    }

    package static func paths(to id: String, in graph: ProjectDependencyGraph, limit: Int) -> [[String]] {
        walk(to: id, parents: parents(in: graph), relations: relations(in: graph), limit: limit)
    }

    package static func depth(of id: String, in graph: ProjectDependencyGraph) -> Int? {
        paths(to: id, in: graph, limit: 1).map(\.count).min().map { $0 - 1 }
    }

    package static func podRule(_ constraint: String?) -> ProjectDependencyRule {
        guard let constraint = constraint?.trimmingCharacters(in: .whitespaces), constraint.isEmpty == false else { return .any }
        guard constraint.hasPrefix("from ") else { return .constraint(constraint) }
        let quoted = quotedValues(constraint)
        guard let location = quoted.first?.value else { return .any }
        for (key, value) in quoted.dropFirst() {
            switch key {
            case "branch": return .branch(value)
            case "tag": return .tag(value)
            case "commit": return .revision(value)
            default: continue
            }
        }
        return isGitAddress(location) ? .any : .path(location)
    }

    private static func relations(in graph: ProjectDependencyGraph) -> [String: ProjectDependencyRelation] {
        Dictionary(graph.dependencies.map { ($0.id, $0.relation) }, uniquingKeysWith: { first, _ in first })
    }

    private static func walk(to id: String, parents: [String: [String]], relations: [String: ProjectDependencyRelation], limit: Int) -> [[String]] {
        var result: [[String]] = []
        var steps = 0
        func visit(_ current: String, _ below: [String]) {
            steps += 1
            guard result.count < limit, steps < walkBudget else { return }
            let path = [current] + below
            if relations[current] == .direct {
                result.append(path)
            }
            for parent in parents[current] ?? [] where path.contains(parent) == false {
                visit(parent, path)
            }
        }
        visit(id, [])
        return result.sorted { $0.count != $1.count ? $0.count < $1.count : $0.lexicographicallyPrecedes($1) }
    }

    // MARK: - Swift packages

    private struct SwiftEntry {
        var key: String
        var name: String
        var location: String
        var kind: ProjectDependencyPinKind
        var version: String?
        var branch: String?
        var revision: String?
        var rule: ProjectDependencyRule?
        var files: [String]
    }

    private static func swiftPackages(_ snapshot: ProjectDependencySnapshot) -> ProjectDependencyGraph {
        var entries: [String: SwiftEntry] = [:]
        var order: [String] = []
        for file in snapshot.resolvedFiles {
            for pin in file.pins {
                let key = pin.identity.lowercased()
                if entries[key] == nil {
                    entries[key] = SwiftEntry(key: key, name: pin.name ?? displayName(of: pin.location), location: pin.location, kind: pin.kind, version: pin.version, branch: pin.branch, revision: pin.revision, rule: nil, files: [])
                    order.append(key)
                }
                if entries[key]?.files.contains(file.path) == false {
                    entries[key]?.files.append(file.path)
                }
            }
        }
        var directKeys: Set<String> = []
        for file in snapshot.requirementFiles {
            for requirement in file.requirements {
                let key = ProjectDependencyAddressPolicy.identity(of: requirement.location, kind: requirement.kind)
                if entries[key] == nil {
                    order.append(key)
                }
                var entry = entries[key] ?? SwiftEntry(key: key, name: displayName(of: requirement.location), location: requirement.location, kind: requirement.kind, version: nil, branch: nil, revision: nil, rule: nil, files: [])
                entry.rule = entry.rule ?? requirement.rule
                if entry.files.contains(file.path) == false {
                    entry.files.append(file.path)
                }
                entries[key] = entry
                directKeys.insert(key)
            }
        }
        let id = { (key: String) in ProjectDependency.id(manager: .swiftPackages, key: key) }
        var needs: [String: [String]] = [:]
        for key in order {
            guard let names = snapshot.packageManifests[key] else { continue }
            var children: [String] = []
            for name in names.map({ $0.lowercased() }) where entries[name] != nil && name != key && children.contains(id(name)) == false {
                children.append(id(name))
            }
            needs[id(key)] = children
        }
        let linkedKeys = order.filter { entries[$0]?.kind != .registry }
        let linksKnown = order.isEmpty == false && linkedKeys.allSatisfy { snapshot.packageManifests[$0] != nil }
        let needed = Set(needs.values.flatMap { $0 })
        let understood = snapshot.requirementFiles.allSatisfy(\.isUnderstood)
        let dependencies = order.compactMap { key -> ProjectDependency? in
            guard let entry = entries[key] else { return nil }
            let relation: ProjectDependencyRelation
            if snapshot.requirementFiles.isEmpty == false {
                relation = directKeys.contains(key) ? .direct : (understood ? .transitive : .unknown)
            } else if linksKnown {
                relation = needed.contains(id(key)) ? .transitive : .direct
            } else {
                relation = .unknown
            }
            return ProjectDependency(
                key: key,
                name: entry.name,
                manager: .swiftPackages,
                version: entry.version,
                branch: entry.branch,
                revision: entry.revision,
                rule: entry.rule,
                source: source(of: entry.location, kind: entry.kind),
                relation: relation,
                files: entry.files,
                checkoutPath: snapshot.checkoutFolders[key],
                newestVersion: nil
            )
        }
        return ProjectDependencyGraph(dependencies: dependencies, needs: needs, linksKnown: linksKnown ? [.swiftPackages] : [])
    }

    private static func source(of location: String, kind: ProjectDependencyPinKind) -> ProjectDependencySource {
        switch kind {
        case .remote: .git(location)
        case .local: .localPath(location)
        case .registry: .registry(location)
        }
    }

    // MARK: - CocoaPods

    private static func cocoaPods(_ snapshot: ProjectDependencySnapshot) -> ProjectDependencyGraph {
        guard let lock = snapshot.podLock, lock.pods.isEmpty == false else { return .empty }
        let id = { (name: String) in ProjectDependency.id(manager: .cocoaPods, key: name.lowercased()) }
        let known = Set(lock.pods.map { id($0.name) })
        let rules = Dictionary(lock.dependencies.map { ($0.name.lowercased(), podRule($0.constraint)) }, uniquingKeysWith: { first, _ in first })
        let podfilePods = Set(snapshot.podfileTargets.flatMap(\.pods).map { ProjectDependencyPodRequirement(name: $0, constraint: nil).rootName.lowercased() })
        var needs: [String: [String]] = [:]
        let dependencies = lock.pods.map { pod -> ProjectDependency in
            let requirement = ProjectDependencyPodRequirement(name: pod.name, constraint: nil)
            let root = requirement.rootName
            let external = lock.externalSources[root] ?? [:]
            let checkout = lock.checkoutOptions[root] ?? [:]
            var children: [String] = []
            for child in pod.needs.map({ id($0.name) }) where known.contains(child) && child != id(pod.name) && children.contains(child) == false {
                children.append(child)
            }
            needs[id(pod.name)] = children
            var files = [lock.path]
            if let podfile = snapshot.podfilePath, podfilePods.contains(root.lowercased()) {
                files.append(podfile)
            }
            return ProjectDependency(
                key: pod.name.lowercased(),
                name: pod.name,
                manager: .cocoaPods,
                version: pod.version,
                branch: external[":branch"],
                revision: checkout[":commit"] ?? external[":commit"],
                rule: rules[pod.name.lowercased()],
                source: podSource(root: root, external: external, lock: lock),
                relation: rules[pod.name.lowercased()] == nil ? .transitive : .direct,
                files: files,
                checkoutPath: nil,
                newestVersion: nil
            )
        }
        return ProjectDependencyGraph(dependencies: dependencies, needs: needs, linksKnown: [.cocoaPods])
    }

    private static func podSource(root: String, external: [String: String], lock: ProjectDependencyPodLock) -> ProjectDependencySource? {
        if let path = external[":path"] {
            return .localPath(path)
        }
        if let git = external[":git"] {
            return .git(git)
        }
        if let podspec = external[":podspec"] {
            return .specRepository(podspec)
        }
        return lock.specRepositories[root].map { .specRepository($0) }
    }

    // MARK: - Helpers

    private static func displayName(of location: String) -> String {
        var last = location.trimmingCharacters(in: CharacterSet(charactersIn: "/ ")).split(whereSeparator: { $0 == "/" || $0 == ":" }).last.map(String.init) ?? location
        if last.lowercased().hasSuffix(".git") {
            last.removeLast(4)
        }
        return last
    }

    private static func quotedValues(_ text: String) -> [(key: String, value: String)] {
        var result: [(String, String)] = []
        var rest = Substring(text)
        while let open = rest.firstIndex(of: "`") {
            let label = rest[..<open].split(whereSeparator: { $0 == " " || $0 == "," }).last.map(String.init) ?? ""
            let afterOpen = rest.index(after: open)
            guard let close = rest[afterOpen...].firstIndex(of: "`") else { break }
            result.append((label, String(rest[afterOpen..<close])))
            rest = rest[rest.index(after: close)...]
        }
        return result
    }

    private static func isGitAddress(_ location: String) -> Bool {
        location.contains("://") || location.hasPrefix("git@") || location.lowercased().hasSuffix(".git")
    }
}
