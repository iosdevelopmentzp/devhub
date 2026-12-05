import Foundation
import DevHubDomain

struct FileProjectDependencyRepository: ProjectDependencyRepository {
    let derivedDataFolder: @Sendable (String) -> URL?

    @concurrent
    func snapshot(checkout: String, container: String?) async -> ProjectDependencySnapshot {
        let found = ProjectDependencyFileFinder().find(checkout: checkout, container: container)
        var snapshot = ProjectDependencySnapshot(checkout: checkout)
        snapshot.files = found.resolved + found.manifests + found.xcodeProjects + [found.podfileLock, found.podsManifest, found.podfile].compactMap { $0 }
        readSwiftPackages(found, into: &snapshot)
        readCheckouts(checkout: checkout, folders: found.containerFolders, into: &snapshot)
        readLocalPackages(into: &snapshot)
        readPods(found, into: &snapshot)
        return snapshot
    }

    // MARK: - Swift packages

    private func readSwiftPackages(_ found: ProjectDependencyFileFinder.Found, into snapshot: inout ProjectDependencySnapshot) {
        for path in found.resolved {
            guard let data = FileManager.default.contents(atPath: path), let file = ProjectDependencyResolvedParser.parse(data, path: path) else {
                snapshot.unreadableFiles.append(path)
                continue
            }
            snapshot.resolvedFiles.append(file)
        }
        for path in found.manifests {
            guard let text = try? String(contentsOfFile: path, encoding: .utf8) else {
                snapshot.unreadableFiles.append(path)
                continue
            }
            snapshot.requirementFiles.append(ProjectDependencyManifestScanner.scan(text, path: path))
        }
        for path in found.xcodeProjects {
            guard let data = FileManager.default.contents(atPath: path), let file = ProjectDependencyXcodeProjectParser.parse(data, path: path) else {
                snapshot.unreadableFiles.append(path)
                continue
            }
            guard file.requirements.isEmpty == false else { continue }
            snapshot.requirementFiles.append(file)
        }
    }

    private func readCheckouts(checkout: String, folders: [String], into snapshot: inout ProjectDependencySnapshot) {
        var roots = [URL(fileURLWithPath: checkout).appendingPathComponent(".build/checkouts")]
        for folder in [checkout] + folders {
            if let derived = derivedDataFolder(folder) {
                roots.append(derived.appendingPathComponent("SourcePackages/checkouts"))
            }
        }
        for root in roots {
            let names = (try? FileManager.default.contentsOfDirectory(atPath: root.path)) ?? []
            for entry in names.filter({ $0.hasPrefix(".") == false }).sorted().map({ root.appendingPathComponent($0) }) {
                let identity = entry.lastPathComponent.lowercased()
                guard snapshot.packageManifests[identity] == nil else { continue }
                readManifest(in: entry, identity: identity, into: &snapshot)
            }
        }
    }

    private func readLocalPackages(into snapshot: inout ProjectDependencySnapshot) {
        let locals = snapshot.requirementFiles.flatMap { file in
            file.requirements.filter { $0.kind == .local }.map { (location: $0.location, base: base(of: file)) }
        } + snapshot.resolvedFiles.flatMap(\.pins).filter { $0.kind == .local }.map { (location: $0.location, base: snapshot.checkout) }
        for local in locals {
            let url = local.location.hasPrefix("/") ? URL(fileURLWithPath: local.location) : URL(fileURLWithPath: local.base).appendingPathComponent(local.location)
            guard FileManager.default.fileExists(atPath: url.path) else {
                snapshot.missingLocalPaths.insert(local.location)
                continue
            }
            let identity = ProjectDependencyAddressPolicy.identity(of: local.location, kind: .local)
            guard snapshot.packageManifests[identity] == nil else { continue }
            readManifest(in: url.standardizedFileURL, identity: identity, into: &snapshot)
        }
    }

    private func readManifest(in folder: URL, identity: String, into snapshot: inout ProjectDependencySnapshot) {
        let manifest = folder.appendingPathComponent("Package.swift")
        guard let text = try? String(contentsOf: manifest, encoding: .utf8) else { return }
        let file = ProjectDependencyManifestScanner.scan(text, path: manifest.path)
        snapshot.packageManifests[identity] = file.requirements.map { ProjectDependencyAddressPolicy.identity(of: $0.location, kind: $0.kind) }
        snapshot.checkoutFolders[identity] = folder.path
    }

    private func base(of file: ProjectDependencyRequirementFile) -> String {
        let url = URL(fileURLWithPath: file.path)
        switch file.origin {
        case .xcodeProject: return url.deletingLastPathComponent().deletingLastPathComponent().path
        case .packageManifest: return url.deletingLastPathComponent().path
        }
    }

    // MARK: - CocoaPods

    private func readPods(_ found: ProjectDependencyFileFinder.Found, into snapshot: inout ProjectDependencySnapshot) {
        if let podfile = found.podfile, let text = try? String(contentsOfFile: podfile, encoding: .utf8) {
            snapshot.podfilePath = podfile
            snapshot.podfileTargets = ProjectDependencyPodfileScanner.targets(text)
        }
        guard let lockPath = found.podfileLock else { return }
        guard let lockText = try? String(contentsOfFile: lockPath, encoding: .utf8), let lock = ProjectDependencyPodLockParser.parse(lockText, path: lockPath) else {
            snapshot.unreadableFiles.append(lockPath)
            return
        }
        snapshot.podLock = lock
        snapshot.podManifestState = manifestState(lockText: lockText, manifest: found.podsManifest)
        let base = URL(fileURLWithPath: lockPath).deletingLastPathComponent()
        for path in lock.externalSources.values.compactMap({ $0[":path"] }) {
            let url = path.hasPrefix("/") ? URL(fileURLWithPath: path) : base.appendingPathComponent(path)
            if FileManager.default.fileExists(atPath: url.path) == false {
                snapshot.missingLocalPaths.insert(path)
            }
        }
    }

    private func manifestState(lockText: String, manifest: String?) -> ProjectDependencyPodManifestState {
        guard let manifest, let manifestText = try? String(contentsOfFile: manifest, encoding: .utf8) else { return .notInstalled }
        let same = manifestText.trimmingCharacters(in: .whitespacesAndNewlines) == lockText.trimmingCharacters(in: .whitespacesAndNewlines)
        return same ? .inSync : .outOfSync
    }
}
