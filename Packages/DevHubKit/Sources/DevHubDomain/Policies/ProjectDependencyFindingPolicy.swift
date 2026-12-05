import Foundation

package enum ProjectDependencyFindingPolicy {
    package static func findings(_ snapshot: ProjectDependencySnapshot, graph: ProjectDependencyGraph) -> [ProjectDependencyFinding] {
        var findings: [ProjectDependencyFinding] = []
        findings += podsState(snapshot)
        findings += noResolvedFile(snapshot)
        findings += missingLocalPaths(snapshot, graph: graph)
        findings += podVersionMismatches(snapshot, graph: graph)
        findings += twoVersions(snapshot, graph: graph)
        findings += twoAddresses(snapshot, graph: graph)
        findings += inBothManagers(graph)
        findings += movingRevisions(graph)
        return findings
    }

    private static func podsState(_ snapshot: ProjectDependencySnapshot) -> [ProjectDependencyFinding] {
        guard let lock = snapshot.podLock else { return [] }
        switch snapshot.podManifestState {
        case .outOfSync: return [.podsOutOfSync(lockFile: lock.path)]
        case .notInstalled: return [.podsNotInstalled(lockFile: lock.path)]
        case .inSync, .noLockFile: return []
        }
    }

    private static func noResolvedFile(_ snapshot: ProjectDependencySnapshot) -> [ProjectDependencyFinding] {
        guard snapshot.resolvedFiles.isEmpty else { return [] }
        let asking = snapshot.requirementFiles.first { file in
            file.requirements.contains { $0.kind != .local }
        }
        return asking.map { [.noResolvedFile(requiredBy: $0.path)] } ?? []
    }

    private static func missingLocalPaths(_ snapshot: ProjectDependencySnapshot, graph: ProjectDependencyGraph) -> [ProjectDependencyFinding] {
        graph.dependencies.compactMap { dependency in
            guard case .localPath(let path) = dependency.source, snapshot.missingLocalPaths.contains(path) else { return nil }
            return .missingLocalPath(id: dependency.id, name: dependency.name, path: path)
        }
    }

    private static func podVersionMismatches(_ snapshot: ProjectDependencySnapshot, graph: ProjectDependencyGraph) -> [ProjectDependencyFinding] {
        guard let lock = snapshot.podLock else { return [] }
        let versions = Dictionary(lock.pods.map { ($0.name.lowercased(), $0) }, uniquingKeysWith: { first, _ in first })
        var findings: [ProjectDependencyFinding] = []
        for pod in lock.pods {
            for need in pod.needs {
                guard let rule = need.constraint, let target = versions[need.name.lowercased()] else { continue }
                guard let version = SemanticVersion(target.version), version.satisfies(rule) == false else { continue }
                findings.append(.podVersionMismatch(id: ProjectDependency.id(manager: .cocoaPods, key: target.name.lowercased()), name: target.name, version: target.version, neededBy: pod.name, rule: rule))
            }
        }
        return findings
    }

    private static func twoVersions(_ snapshot: ProjectDependencySnapshot, graph: ProjectDependencyGraph) -> [ProjectDependencyFinding] {
        guard snapshot.resolvedFiles.count > 1 else { return [] }
        var seen: [String: [(version: String, file: String)]] = [:]
        var order: [String] = []
        for file in snapshot.resolvedFiles {
            for pin in file.pins {
                let key = pin.identity.lowercased()
                guard let version = pin.version ?? pin.revision.map({ String($0.prefix(7)) }) else { continue }
                if seen[key] == nil {
                    order.append(key)
                }
                seen[key, default: []].append((version, file.path))
            }
        }
        return order.compactMap { key in
            let entries = seen[key] ?? []
            let versions = unique(entries.map(\.version))
            guard versions.count > 1 else { return nil }
            let id = ProjectDependency.id(manager: .swiftPackages, key: key)
            return .twoVersions(id: id, name: graph.dependency(id)?.name ?? key, versions: versions, files: unique(entries.map(\.file)))
        }
    }

    private static func twoAddresses(_ snapshot: ProjectDependencySnapshot, graph: ProjectDependencyGraph) -> [ProjectDependencyFinding] {
        var addresses: [String: [String]] = [:]
        var order: [String] = []
        let pins = snapshot.resolvedFiles.flatMap(\.pins).filter { $0.kind == .remote }.map { ($0.identity.lowercased(), $0.location) }
        let requirements = snapshot.requirementFiles.flatMap(\.requirements).filter { $0.kind == .remote }.map {
            (ProjectDependencyAddressPolicy.identity(of: $0.location, kind: .remote), $0.location)
        }
        for (key, location) in pins + requirements {
            let trimmed = location.trimmingCharacters(in: .whitespaces)
            if addresses[key] == nil {
                order.append(key)
            }
            if addresses[key, default: []].contains(trimmed) == false {
                addresses[key, default: []].append(trimmed)
            }
        }
        return order.compactMap { key in
            guard let list = addresses[key], list.count > 1 else { return nil }
            let id = ProjectDependency.id(manager: .swiftPackages, key: key)
            return .twoAddresses(id: id, name: graph.dependency(id)?.name ?? key, addresses: list)
        }
    }

    private static func inBothManagers(_ graph: ProjectDependencyGraph) -> [ProjectDependencyFinding] {
        let packages = graph.dependencies.filter { $0.manager == .swiftPackages }
        var reported: Set<String> = []
        var findings: [ProjectDependencyFinding] = []
        for pod in graph.dependencies where pod.manager == .cocoaPods {
            let root = ProjectDependencyPodRequirement(name: pod.name, constraint: nil).rootName.lowercased()
            guard reported.contains(root) == false else { continue }
            guard let package = packages.first(where: { $0.key == root || $0.name.lowercased() == root }) else { continue }
            reported.insert(root)
            findings.append(.inBothManagers(name: package.name, packageID: package.id, podID: pod.id))
        }
        return findings
    }

    private static func movingRevisions(_ graph: ProjectDependencyGraph) -> [ProjectDependencyFinding] {
        graph.dependencies.compactMap { dependency in
            if case .branch(let branch) = dependency.rule {
                return .followsBranch(id: dependency.id, name: dependency.name, branch: branch)
            }
            if let branch = dependency.branch {
                return .followsBranch(id: dependency.id, name: dependency.name, branch: branch)
            }
            if case .revision(let revision) = dependency.rule {
                return .bareRevision(id: dependency.id, name: dependency.name, revision: revision)
            }
            guard dependency.manager == .swiftPackages, case .git = dependency.source, dependency.version == nil, let revision = dependency.revision else { return nil }
            return .bareRevision(id: dependency.id, name: dependency.name, revision: revision)
        }
    }

    private static func unique(_ values: [String]) -> [String] {
        var result: [String] = []
        for value in values where result.contains(value) == false {
            result.append(value)
        }
        return result
    }
}
