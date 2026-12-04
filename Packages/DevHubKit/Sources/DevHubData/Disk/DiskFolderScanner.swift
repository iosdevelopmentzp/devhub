import Foundation
import DevHubDomain

enum DiskFolderScanner {
    static let cacheFolders: [(kind: DiskCleanupKind, path: String)] = [
        (.documentationCache, "Library/Developer/Xcode/DocumentationCache"),
        (.xcodeCache, "Library/Caches/com.apple.dt.Xcode"),
        (.swiftPMCache, "Library/Caches/org.swift.swiftpm"),
        (.cocoaPodsCache, "Library/Caches/CocoaPods"),
        (.carthageCache, "Library/Caches/org.carthage.CarthageKit"),
        (.homebrewCache, "Library/Caches/Homebrew"),
        (.npmCache, ".npm/_cacache"),
        (.yarnCache, "Library/Caches/Yarn"),
        (.pipCache, "Library/Caches/pip"),
        (.gradleCache, ".gradle/caches"),
        (.goBuildCache, "Library/Caches/go-build"),
    ]

    static let simulatorSets: [(kind: DiskCleanupKind, path: String)] = [
        (.previewSimulators, "Library/Developer/Xcode/UserData/Previews/Simulator Devices"),
        (.testSimulators, "Library/Developer/XCTestDevices"),
    ]

    static func items(home: URL, derivedDataRoot: URL) -> [DiskCleanupItem] {
        let xcode = home.appendingPathComponent("Library/Developer/Xcode")
        var items = derivedData(root: derivedDataRoot)
        items += sharedBuildCaches(root: derivedDataRoot)
        items += deviceSupport(in: xcode)
        items += archives(in: xcode.appendingPathComponent("Archives"))
        items += children(of: home.appendingPathComponent("Library/Logs/CoreSimulator"), kind: .simulatorLogs)
        items += simulatorSets.flatMap { simulatorSet(home.appendingPathComponent($0.path), kind: $0.kind) }
        items += cacheFolders.flatMap { folder(home.appendingPathComponent($0.path), kind: $0.kind) }
        return items
    }

    static func derivedData(root: URL) -> [DiskCleanupItem] {
        var stale: [String] = []
        var live: [DiskCleanupItem] = []
        for folder in contents(of: root) {
            guard let workspace = workspacePath(of: folder) else { continue }
            guard FileManager.default.fileExists(atPath: workspace) else {
                stale.append(folder.path)
                continue
            }
            live.append(DiskCleanupItem(
                id: "derivedData:" + folder.path,
                kind: .derivedData,
                name: (workspace as NSString).lastPathComponent,
                detail: workspace,
                paths: [folder.path]
            ))
        }
        guard stale.isEmpty == false else { return live }
        return [DiskCleanupItem(id: DiskCleanupKind.staleDerivedData.rawValue, kind: .staleDerivedData, paths: stale, count: stale.count)] + live
    }

    static func sharedBuildCaches(root: URL) -> [DiskCleanupItem] {
        let paths = contents(of: root).filter { $0.pathExtension == "noindex" && hasContents($0) }.map(\.path)
        guard paths.isEmpty == false else { return [] }
        return [DiskCleanupItem(id: DiskCleanupKind.sharedBuildCaches.rawValue, kind: .sharedBuildCaches, paths: paths, count: paths.count)]
    }

    static func deviceSupport(in xcode: URL) -> [DiskCleanupItem] {
        let suffix = " DeviceSupport"
        return contents(of: xcode).filter { $0.lastPathComponent.hasSuffix(suffix) }.flatMap { platform in
            contents(of: platform).filter(\.hasDirectoryPath).map { version in
                DiskCleanupItem(
                    id: "deviceSupport:" + version.path,
                    kind: .deviceSupport,
                    name: version.lastPathComponent,
                    detail: String(platform.lastPathComponent.dropLast(suffix.count)),
                    paths: [version.path],
                    lastUsed: modificationDate(of: version)
                )
            }
        }
    }

    static func archives(in folder: URL) -> [DiskCleanupItem] {
        contents(of: folder).flatMap { contents(of: $0) }.filter { $0.pathExtension == "xcarchive" }.map { archive in
            let info = PlistReader.dictionary(at: archive.appendingPathComponent("Info.plist"))
            return DiskCleanupItem(
                id: "archive:" + archive.path,
                kind: .archives,
                name: archive.deletingPathExtension().lastPathComponent,
                detail: version(from: info?["ApplicationProperties"] as? [String: Any]),
                paths: [archive.path],
                lastUsed: info?["CreationDate"] as? Date ?? modificationDate(of: archive)
            )
        }
    }

    private static func version(from properties: [String: Any]?) -> String? {
        guard let short = properties?["CFBundleShortVersionString"] as? String else { return nil }
        guard let build = properties?["CFBundleVersion"] as? String else { return short }
        return "\(short) (\(build))"
    }

    private static func children(of folder: URL, kind: DiskCleanupKind) -> [DiskCleanupItem] {
        let paths = contents(of: folder).map(\.path)
        guard paths.isEmpty == false else { return [] }
        return [DiskCleanupItem(id: kind.rawValue, kind: kind, paths: paths, count: paths.count)]
    }

    private static func simulatorSet(_ url: URL, kind: DiskCleanupKind) -> [DiskCleanupItem] {
        let devices = contents(of: url).filter(\.hasDirectoryPath)
        guard devices.isEmpty == false else { return [] }
        return [DiskCleanupItem(id: kind.rawValue, kind: kind, paths: [url.path], count: devices.count)]
    }

    private static func folder(_ url: URL, kind: DiskCleanupKind) -> [DiskCleanupItem] {
        guard hasContents(url) else { return [] }
        return [DiskCleanupItem(id: kind.rawValue, kind: kind, paths: [url.path])]
    }

    private static func hasContents(_ url: URL) -> Bool {
        ((try? FileManager.default.contentsOfDirectory(atPath: url.path)) ?? []).isEmpty == false
    }

    private static func contents(of folder: URL) -> [URL] {
        let urls = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])) ?? []
        return urls.sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    private static func modificationDate(of url: URL) -> Date? {
        (try? url.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate
    }

    private static func workspacePath(of folder: URL) -> String? {
        PlistReader.dictionary(at: folder.appendingPathComponent("info.plist"))?["WorkspacePath"] as? String
    }
}
