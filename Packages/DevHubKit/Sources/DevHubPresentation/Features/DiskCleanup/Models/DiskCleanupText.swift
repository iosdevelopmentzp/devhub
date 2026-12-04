import Foundation
import DevHubDomain
import DevHubUI

enum DiskCleanupText {
    static let permanent = "This cannot be undone. Nothing goes to the Trash."
    static let xcodeOpen = "Xcode is open. A build or an index that runs now can fail."

    static func title(for item: DiskCleanupItem) -> String {
        switch item.kind {
        case .staleDerivedData: "DerivedData of deleted projects"
        case .derivedData: item.name ?? "DerivedData"
        case .sharedBuildCaches: "Shared build caches"
        case .documentationCache: "Documentation cache"
        case .xcodeCache: "Xcode cache"
        case .deviceSupport: item.name ?? "Device support files"
        case .archives: item.name ?? "Archive"
        case .unavailableSimulators: "Unavailable simulators"
        case .previewSimulators: "Preview simulators"
        case .testSimulators: "Test simulator clones"
        case .simulatorLogs: "Simulator logs"
        case .simulatorData: item.name ?? "Simulator"
        case .simulatorRuntime: item.name ?? "Simulator runtime"
        case .swiftPMCache: "Swift Package Manager cache"
        case .cocoaPodsCache: "CocoaPods cache"
        case .carthageCache: "Carthage cache"
        case .homebrewCache: "Homebrew downloads"
        case .npmCache: "npm cache"
        case .yarnCache: "Yarn cache"
        case .pipCache: "pip cache"
        case .gradleCache: "Gradle caches"
        case .goBuildCache: "Go build cache"
        }
    }

    static func groupTitle(for kind: DiskCleanupKind) -> String {
        switch kind {
        case .derivedData: "DerivedData by project"
        case .deviceSupport: "Device support files"
        case .archives: "Archives"
        case .simulatorData: "Simulator data"
        case .simulatorRuntime: "Simulator runtimes"
        default: kind.rawValue
        }
    }

    static func groupNoun(for kind: DiskCleanupKind) -> String {
        switch kind {
        case .derivedData: "project"
        case .deviceSupport: "version"
        case .archives: "archive"
        case .simulatorData: "simulator"
        case .simulatorRuntime: "runtime"
        default: "item"
        }
    }

    static func areaTitle(for area: DiskCleanupArea) -> String {
        switch area {
        case .xcode: "Xcode"
        case .simulators: "Simulators"
        case .packages: "Package managers"
        }
    }

    static func operationTitle(for item: DiskCleanupItem) -> String {
        switch item.kind {
        case .derivedData: "Delete DerivedData of \(title(for: item))"
        case .deviceSupport: "Delete device support of \(title(for: item))"
        case .archives: "Delete the archive \(title(for: item))"
        case .simulatorData: "Erase \(title(for: item))"
        case .simulatorRuntime: "Delete the \(title(for: item)) simulator runtime"
        default: "Delete \(title(for: item))"
        }
    }

    static func bulkTitle(count: Int) -> String {
        "Clean \(CountText.count(count, "place"))"
    }

    static func command(for item: DiskCleanupItem) -> String {
        switch item.kind {
        case .unavailableSimulators: "xcrun simctl delete unavailable"
        case .simulatorRuntime: "xcrun simctl runtime delete \(item.runtimeID ?? "")"
        case .simulatorData: "xcrun simctl erase \(item.deviceID ?? "")"
        case .previewSimulators: "xcrun simctl --set previews delete all"
        case .testSimulators: "xcrun simctl --set testing delete all"
        default: "rm -rf " + (item.paths.count == 1 ? item.paths[0].abbreviatingHome : CountText.count(item.paths.count, "folder"))
        }
    }

    static func detail(for item: DiskCleanupItem) -> String {
        let path = item.paths.first?.abbreviatingHome ?? ""
        switch item.kind {
        case .staleDerivedData:
            return "\(CountText.count(item.count, "folder")) whose project is gone"
        case .derivedData:
            return item.detail?.abbreviatingHome ?? ""
        case .sharedBuildCaches:
            return "Module, package and symbol caches in DerivedData · the next build makes them again"
        case .documentationCache, .xcodeCache:
            return "\(path) · Xcode builds it again"
        case .deviceSupport:
            return facts([item.detail, item.lastUsed.map { "copied \($0.relativeDescription)" }])
        case .archives:
            return facts([item.detail.map { "version \($0)" }, item.lastUsed.map { "made \($0.relativeDescription)" }])
        case .unavailableSimulators:
            return "\(CountText.count(item.count, "simulator")) whose runtime is not installed"
        case .previewSimulators:
            return "\(CountText.count(item.count, "simulator")) that Xcode keeps for previews · Xcode creates them again"
        case .testSimulators:
            return "\(CountText.count(item.count, "clone")) from parallel tests · Xcode creates them again"
        case .simulatorLogs:
            return "\(CountText.count(item.count, "folder")) in ~/Library/Logs/CoreSimulator"
        case .simulatorData:
            return facts([item.detail, item.lastUsed.map { "booted \($0.relativeDescription)" }, item.isInUse ? "shut it down to erase it" : nil])
        case .simulatorRuntime:
            return facts(["build \(item.detail ?? "?")", item.lastUsed.map { "used \($0.relativeDescription)" }])
        case .swiftPMCache:
            return "\(path) · packages download again on the next resolve"
        case .cocoaPodsCache:
            return "\(path) · pods download again on the next install"
        case .carthageCache:
            return "\(path) · frameworks download again on the next update"
        case .homebrewCache:
            return "\(path) · installed formulae stay"
        case .npmCache, .yarnCache, .pipCache:
            return "\(path) · packages download again on the next install"
        case .gradleCache:
            return "\(path) · dependencies download again on the next build"
        case .goBuildCache:
            return "\(path) · the next build compiles again"
        }
    }

    static func warnings(for kind: DiskCleanupKind) -> [String] {
        switch kind {
        case .derivedData: ["The next build of this project starts from the beginning."]
        case .sharedBuildCaches: ["The next build of every project compiles the modules and resolves the packages again."]
        case .deviceSupport: ["The next debug session on a device with this system waits while Xcode copies its files again."]
        case .archives: ["An archive keeps the dSYM files of a shipped build. Crash reports of that build cannot be symbolicated after this."]
        case .unavailableSimulators: ["The data of these simulators is deleted too."]
        case .previewSimulators: ["A preview that runs now stops. Xcode creates the simulators again."]
        case .testSimulators: ["A test run that uses the clones now fails."]
        case .simulatorData: ["Every app on this simulator and its data is deleted. The simulator itself stays."]
        case .simulatorRuntime: ["Simulators of this runtime stop working until you install it again in Xcode → Settings → Components."]
        default: []
        }
    }

    static func result(_ result: DiskCleanupResult) -> String {
        let cleaned = "Deleted \(ByteFormat.text(result.freed)) in \(CountText.count(result.cleanedCount, "place"))."
        guard result.failedCount > 0 else { return cleaned }
        let failed = "\(CountText.count(result.failedCount, "delete")) failed: see the operation card."
        return result.cleanedCount > 0 ? "\(cleaned) \(failed)" : failed
    }

    private static func facts(_ parts: [String?]) -> String {
        parts.compactMap { $0 }.joined(separator: " · ")
    }
}
