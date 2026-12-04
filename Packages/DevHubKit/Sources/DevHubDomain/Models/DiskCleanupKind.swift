import Foundation

package enum DiskCleanupKind: String, Hashable, Sendable, CaseIterable {
    case staleDerivedData
    case derivedData
    case sharedBuildCaches
    case documentationCache
    case xcodeCache
    case deviceSupport
    case archives
    case unavailableSimulators
    case previewSimulators
    case testSimulators
    case simulatorLogs
    case simulatorData
    case simulatorRuntime
    case swiftPMCache
    case cocoaPodsCache
    case carthageCache
    case homebrewCache
    case npmCache
    case yarnCache
    case pipCache
    case gradleCache
    case goBuildCache
}
