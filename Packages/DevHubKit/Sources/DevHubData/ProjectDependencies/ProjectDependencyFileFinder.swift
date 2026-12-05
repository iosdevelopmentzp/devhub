import Foundation

struct ProjectDependencyFileFinder {
    struct Found: Equatable {
        var resolved: [String] = []
        var xcodeProjects: [String] = []
        var manifests: [String] = []
        var podfileLock: String?
        var podfile: String?
        var podsManifest: String?
        var containerFolders: [String] = []
    }

    private static let skippedFolders: Set<String> = ["Pods", "build", "DerivedData", "node_modules", "Carthage", "vendor", "fastlane"]

    let fileManager = FileManager.default

    func find(checkout: String, container: String?) -> Found {
        let root = URL(fileURLWithPath: checkout).standardizedFileURL
        var found = Found()
        var topFolders = [root]
        if let container, container.isEmpty == false {
            let url = container.hasPrefix("/") ? URL(fileURLWithPath: container) : root.appendingPathComponent(container)
            let folder = url.deletingLastPathComponent().standardizedFileURL
            if folder != root {
                topFolders.append(folder)
            }
        }
        for folder in topFolders {
            scan(folder, into: &found, readsManifest: true)
        }
        for folder in subfolders(of: root) where topFolders.contains(folder) == false {
            scan(folder, into: &found, readsManifest: false)
        }
        return found
    }

    private func scan(_ folder: URL, into found: inout Found, readsManifest: Bool) {
        add(folder.appendingPathComponent("Package.resolved"), to: &found.resolved)
        if readsManifest {
            add(folder.appendingPathComponent("Package.swift"), to: &found.manifests)
        }
        let lock = folder.appendingPathComponent("Podfile.lock")
        if found.podfileLock == nil, exists(lock) {
            found.podfileLock = lock.path
            let podfile = folder.appendingPathComponent("Podfile")
            found.podfile = exists(podfile) ? podfile.path : nil
            let manifest = folder.appendingPathComponent("Pods/Manifest.lock")
            found.podsManifest = exists(manifest) ? manifest.path : nil
        } else if found.podfile == nil, found.podfileLock == nil, exists(folder.appendingPathComponent("Podfile")) {
            found.podfile = folder.appendingPathComponent("Podfile").path
        }
        for entry in children(of: folder) {
            switch entry.pathExtension {
            case "xcodeproj":
                add(entry.appendingPathComponent("project.pbxproj"), to: &found.xcodeProjects)
                add(entry.appendingPathComponent("project.xcworkspace/xcshareddata/swiftpm/Package.resolved"), to: &found.resolved)
                addFolder(folder, to: &found)
            case "xcworkspace":
                add(entry.appendingPathComponent("xcshareddata/swiftpm/Package.resolved"), to: &found.resolved)
                addFolder(folder, to: &found)
            default:
                continue
            }
        }
    }

    private func subfolders(of root: URL) -> [URL] {
        children(of: root).filter { entry in
            var isDirectory: ObjCBool = false
            guard entry.lastPathComponent.hasPrefix(".") == false, fileManager.fileExists(atPath: entry.path, isDirectory: &isDirectory), isDirectory.boolValue else { return false }
            guard ["xcodeproj", "xcworkspace", "app", "bundle", "framework", "xcassets"].contains(entry.pathExtension) == false else { return false }
            return Self.skippedFolders.contains(entry.lastPathComponent) == false
        }
    }

    private func children(of folder: URL) -> [URL] {
        let names = (try? fileManager.contentsOfDirectory(atPath: folder.path)) ?? []
        return names.sorted().map { folder.appendingPathComponent($0) }
    }

    private func add(_ url: URL, to list: inout [String]) {
        guard exists(url), list.contains(url.path) == false else { return }
        list.append(url.path)
    }

    private func addFolder(_ folder: URL, to found: inout Found) {
        guard found.containerFolders.contains(folder.path) == false else { return }
        found.containerFolders.append(folder.path)
    }

    private func exists(_ url: URL) -> Bool {
        fileManager.fileExists(atPath: url.path)
    }
}
