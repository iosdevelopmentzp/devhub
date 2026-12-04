import Foundation

package enum DiskCleanupPolicy {
    package static let minimumSimulatorDataSize: Int64 = 100_000_000

    package static func roots(home: URL, derivedDataRoot: URL) -> [String] {
        [
            derivedDataRoot.path,
            home.appendingPathComponent("Library/Developer/Xcode").path,
            home.appendingPathComponent("Library/Caches").path,
            home.appendingPathComponent("Library/Logs/CoreSimulator").path,
            home.appendingPathComponent(".npm").path,
            home.appendingPathComponent(".gradle").path,
        ]
    }

    package static func isRemovable(_ path: String, roots: [String]) -> Bool {
        guard path.hasPrefix("/"), path.split(separator: "/").contains("..") == false else { return false }
        let target = standardized(path)
        return roots.contains { root in
            let parent = standardized(root)
            return parent.count > 1 && target.hasPrefix(parent + "/")
        }
    }

    package static func totalSize(of items: [DiskCleanupItem], sizes: [DiskCleanupItem.ID: Int64]) -> Int64 {
        items.reduce(0) { total, item in total + (sizes[item.id] ?? item.size ?? 0) }
    }

    package static func area(of kind: DiskCleanupKind) -> DiskCleanupArea {
        switch kind {
        case .staleDerivedData, .derivedData, .sharedBuildCaches, .documentationCache, .xcodeCache, .deviceSupport, .archives:
            .xcode
        case .unavailableSimulators, .previewSimulators, .testSimulators, .simulatorLogs, .simulatorData, .simulatorRuntime:
            .simulators
        case .swiftPMCache, .cocoaPodsCache, .carthageCache, .homebrewCache, .npmCache, .yarnCache, .pipCache, .gradleCache, .goBuildCache:
            .packages
        }
    }

    package static func safety(of kind: DiskCleanupKind) -> DiskCleanupSafety {
        switch kind {
        case .staleDerivedData, .unavailableSimulators, .simulatorLogs:
            .leftover
        case .archives, .simulatorData, .simulatorRuntime:
            .review
        case .derivedData, .sharedBuildCaches, .documentationCache, .xcodeCache, .deviceSupport, .previewSimulators, .testSimulators,
             .swiftPMCache, .cocoaPodsCache, .carthageCache, .homebrewCache, .npmCache, .yarnCache, .pipCache, .gradleCache, .goBuildCache:
            .regenerated
        }
    }

    package static func isListedOneByOne(_ kind: DiskCleanupKind) -> Bool {
        switch kind {
        case .derivedData, .deviceSupport, .archives, .simulatorData, .simulatorRuntime: true
        default: false
        }
    }

    package static func usesXcode(_ kind: DiskCleanupKind) -> Bool {
        switch kind {
        case .derivedData, .sharedBuildCaches, .documentationCache, .xcodeCache, .previewSimulators, .testSimulators: true
        default: false
        }
    }

    package static func canClean(_ item: DiskCleanupItem) -> Bool {
        item.isInUse == false
    }

    package static func selection(for preset: DiskCleanupPreset, in items: [DiskCleanupItem]) -> Set<DiskCleanupItem.ID> {
        let chosen = items.filter { item in
            guard canClean(item) else { return false }
            switch preset {
            case .recommended: return safety(of: item.kind) == .leftover
            case .safe: return safety(of: item.kind) != .review
            case .none: return false
            }
        }
        return Set(chosen.map(\.id))
    }

    private static func standardized(_ path: String) -> String {
        let value = URL(fileURLWithPath: path).standardizedFileURL.path
        return value.count > 1 && value.hasSuffix("/") ? String(value.dropLast()) : value
    }
}
