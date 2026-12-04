import Foundation
import Testing
@testable import DevHubDomain

@Suite struct DiskCleanupPolicyTests {
    private let roots = DiskCleanupPolicy.roots(home: URL(fileURLWithPath: "/Users/alex"), derivedDataRoot: URL(fileURLWithPath: "/Users/alex/Library/Developer/Xcode/DerivedData"))

    @Test func theRootsAreTheFoldersOfTheDiskTool() {
        #expect(roots == [
            "/Users/alex/Library/Developer/Xcode/DerivedData",
            "/Users/alex/Library/Developer/Xcode",
            "/Users/alex/Library/Caches",
            "/Users/alex/Library/Logs/CoreSimulator",
            "/Users/alex/.npm",
            "/Users/alex/.gradle",
        ])
    }

    @Test func theNewFoldersCanBeRemovedAndTheirParentsCannot() {
        #expect(DiskCleanupPolicy.isRemovable("/Users/alex/Library/Logs/CoreSimulator/A1B2", roots: roots))
        #expect(DiskCleanupPolicy.isRemovable("/Users/alex/.npm/_cacache", roots: roots))
        #expect(DiskCleanupPolicy.isRemovable("/Users/alex/.gradle/caches", roots: roots))
        #expect(DiskCleanupPolicy.isRemovable("/Users/alex/Library/Logs/DiagnosticReports/a.ips", roots: roots) == false)
        #expect(DiskCleanupPolicy.isRemovable("/Users/alex/.npm", roots: roots) == false)
        #expect(DiskCleanupPolicy.isRemovable("/Users/alex/.ssh/id_ed25519", roots: roots) == false)
    }

    @Test func aPathInsideARootCanBeRemoved() {
        #expect(DiskCleanupPolicy.isRemovable("/Users/alex/Library/Developer/Xcode/DerivedData/ExampleApp-abc", roots: roots))
        #expect(DiskCleanupPolicy.isRemovable("/Users/alex/Library/Developer/Xcode/Archives/2026-10-01", roots: roots))
        #expect(DiskCleanupPolicy.isRemovable("/Users/alex/Library/Caches/CocoaPods", roots: roots))
    }

    @Test func aRootItselfAndPathsOutsideAreRefused() {
        #expect(DiskCleanupPolicy.isRemovable("/Users/alex/Library/Caches", roots: roots) == false)
        #expect(DiskCleanupPolicy.isRemovable("/Users/alex/Library/Caches/", roots: roots) == false)
        #expect(DiskCleanupPolicy.isRemovable("/Users/alex/Documents/example-app", roots: roots) == false)
        #expect(DiskCleanupPolicy.isRemovable("/Users/alex/Library/CachesOther/x", roots: roots) == false)
        #expect(DiskCleanupPolicy.isRemovable("relative/Library/Caches/x", roots: roots) == false)
    }

    @Test func aPathThatClimbsOutIsRefused() {
        #expect(DiskCleanupPolicy.isRemovable("/Users/alex/Library/Caches/../Mail", roots: roots) == false)
        #expect(DiskCleanupPolicy.isRemovable("/Users/alex/Library/Caches/x", roots: ["/"]) == false)
    }

    @Test func theTotalPrefersMeasuredSizes() {
        let items = [
            DiskCleanupItem(id: "a", kind: .archives, size: 10),
            DiskCleanupItem(id: "b", kind: .swiftPMCache),
            DiskCleanupItem(id: "c", kind: .simulatorRuntime, size: 5),
        ]

        #expect(DiskCleanupPolicy.totalSize(of: items, sizes: ["a": 30, "b": 7]) == 42)
    }

    @Test func everyKindHasAnAreaAndASafetyLevel() {
        #expect(DiskCleanupPolicy.area(of: .sharedBuildCaches) == .xcode)
        #expect(DiskCleanupPolicy.area(of: .simulatorData) == .simulators)
        #expect(DiskCleanupPolicy.area(of: .npmCache) == .packages)
        #expect(Set(DiskCleanupKind.allCases.map(DiskCleanupPolicy.area)) == Set(DiskCleanupArea.allCases))
        #expect(DiskCleanupKind.allCases.filter { DiskCleanupPolicy.safety(of: $0) == .leftover } == [.staleDerivedData, .unavailableSimulators, .simulatorLogs])
        #expect(DiskCleanupKind.allCases.filter { DiskCleanupPolicy.safety(of: $0) == .review } == [.archives, .simulatorData, .simulatorRuntime])
    }

    @Test func theKindsWithManyItemsAreListedOneByOne() {
        #expect(DiskCleanupKind.allCases.filter(DiskCleanupPolicy.isListedOneByOne) == [.derivedData, .deviceSupport, .archives, .simulatorData, .simulatorRuntime])
    }

    @Test func theKindsThatXcodeWritesAreKnown() {
        #expect(DiskCleanupKind.allCases.filter(DiskCleanupPolicy.usesXcode) == [.derivedData, .sharedBuildCaches, .documentationCache, .xcodeCache, .previewSimulators, .testSimulators])
    }

    @Test func aPresetSelectsByTheSafetyLevelAndSkipsWhatIsInUse() {
        let items = [
            DiskCleanupItem(id: "stale", kind: .staleDerivedData),
            DiskCleanupItem(id: "cache", kind: .swiftPMCache),
            DiskCleanupItem(id: "archive", kind: .archives),
            DiskCleanupItem(id: "booted", kind: .simulatorData, isInUse: true),
            DiskCleanupItem(id: "logs", kind: .simulatorLogs),
        ]

        #expect(DiskCleanupPolicy.selection(for: .recommended, in: items) == ["stale", "logs"])
        #expect(DiskCleanupPolicy.selection(for: .safe, in: items) == ["stale", "cache", "logs"])
        #expect(DiskCleanupPolicy.selection(for: .none, in: items).isEmpty)
        #expect(DiskCleanupPolicy.canClean(items[3]) == false)
        #expect(DiskCleanupPolicy.canClean(items[2]))
    }
}
