import Foundation
import Testing
import DevHubDomain
import DevHubTestSupport
@testable import DevHubPresentation

@Suite struct DiskCleanupStoreTests {
    private let harness = StoreHarness()
    private let stale = DiskCleanupItem(id: "staleDerivedData", kind: .staleDerivedData, paths: ["/Users/alex/Library/Developer/Xcode/DerivedData/Old-abc"], count: 1)
    private let cache = DiskCleanupItem(id: "swiftPMCache", kind: .swiftPMCache, paths: ["/Users/alex/Library/Caches/org.swift.swiftpm"])
    private let runtime = DiskCleanupItem(id: "runtime:x", kind: .simulatorRuntime, name: "iOS 18.6", size: 9_000, runtimeID: "x")
    private let booted = DiskCleanupItem(id: "simulatorData:b", kind: .simulatorData, name: "iPhone 17 Pro", size: 500, deviceID: "b", isInUse: true)
    private let volume = DiskVolume(name: "Macintosh HD", total: 1000, available: 300)

    private var store: DiskCleanupStore {
        harness.diskCleanup
    }

    // MARK: Scan

    @Test func aScanReadsTheStatusListsTheItemsAndMeasuresOnlyTheUnknownSizes() async {
        harness.spies.diskCleanup.statusResult = DiskCleanupStatus(volume: volume, isXcodeRunning: true)
        harness.spies.diskCleanup.itemsResult = .success([cache, runtime])
        harness.spies.diskCleanup.sizes = ["swiftPMCache": 4_000]

        await store.scan()

        #expect(store.items == [cache, runtime])
        #expect(store.sizes == ["swiftPMCache": 4_000])
        #expect(store.status == DiskCleanupStatus(volume: volume, isXcodeRunning: true))
        #expect(store.measuringIDs.isEmpty)
        #expect(store.isScanning == false)
        #expect(harness.spies.diskCleanup.calls == [.status, .items, .size("swiftPMCache")])
    }

    @Test func openScansOnceAndThenOnlyReadsTheStatus() async {
        harness.spies.diskCleanup.itemsResult = .success([runtime])

        await store.open()
        await store.open()

        #expect(harness.spies.diskCleanup.calls == [.status, .items, .status])
    }

    @Test func aFailedScanShowsTheReason() async {
        harness.spies.diskCleanup.itemsResult = .failure(DiskCleanupError.command("xcrun: error: unable to find utility \"simctl\""))

        await store.scan()

        #expect(store.failure == "xcrun: error: unable to find utility \"simctl\"")
        #expect(store.hasScanned == false)
        #expect(harness.lastActivity?.title == "Cannot read the disk usage")
    }

    // MARK: Selection

    @Test func theFirstScanSelectsTheLeftoversAndALaterScanKeepsTheChoice() async {
        harness.spies.diskCleanup.itemsResult = .success([stale, cache, runtime])
        await store.scan()

        #expect(store.selection == ["staleDerivedData"])

        store.toggle("swiftPMCache")
        store.toggle("staleDerivedData")
        harness.spies.diskCleanup.itemsResult = .success([stale, cache])
        await store.scan()

        #expect(store.selection == ["swiftPMCache"])
    }

    @Test func aPresetReplacesTheSelection() async {
        harness.spies.diskCleanup.itemsResult = .success([stale, cache, runtime, booted])
        await store.scan()

        store.select(.safe)
        #expect(store.selection == ["staleDerivedData", "swiftPMCache"])

        store.select(.none)
        #expect(store.selection.isEmpty)

        store.select(.recommended)
        #expect(store.selection == ["staleDerivedData"])
    }

    @Test func aGroupIsSelectedTogetherAndAnItemInUseStaysOut() async {
        harness.spies.diskCleanup.itemsResult = .success([cache, runtime, booted])
        await store.scan()

        store.setSelected(["runtime:x", "simulatorData:b", "unknown"], true)
        #expect(store.selection == ["runtime:x"])

        store.toggle("simulatorData:b")
        #expect(store.selection == ["runtime:x"])

        store.setSelected(["runtime:x"], false)
        #expect(store.selection.isEmpty)
    }

    // MARK: Clean one

    @Test func cleaningRemovesTheLineAfterTheOperation() async throws {
        harness.spies.diskCleanup.itemsResult = .success([cache, runtime])
        await store.scan()
        store.toggle("runtime:x")

        store.clean("runtime:x")

        #expect(store.busyIDs == ["runtime:x"])
        try await waitUntil { store.busyIDs.isEmpty }
        #expect(store.items == [cache])
        #expect(store.selection.isEmpty)
        #expect(store.lastResult == DiskCleanupResult(freed: 9_000, cleanedCount: 1, failedCount: 0))
        #expect(harness.spies.diskCleanup.calls.contains(.clean("runtime:x")))
        #expect(harness.operations.latest(at: .disk)?.title == "Delete the iOS 18.6 simulator runtime")
        #expect(harness.operations.latest(at: .disk)?.status == .succeeded)
        #expect(harness.lastActivity?.title == "Delete the iOS 18.6 simulator runtime")
    }

    @Test func aFailedCleanKeepsTheLineAndTheReason() async throws {
        harness.spies.diskCleanup.itemsResult = .success([cache])
        harness.spies.diskCleanup.cleanError = DiskCleanupError.notAllowed("/Users/alex/Documents")
        await store.scan()

        store.clean("swiftPMCache")

        try await waitUntil { store.busyIDs.isEmpty }
        #expect(store.items == [cache])
        #expect(store.lastResult == nil)
        #expect(harness.operations.latest(at: .disk)?.failureMessage == DiskCleanupError.notAllowed("/Users/alex/Documents").localizedDescription)
        #expect(harness.lastActivity?.title == "Delete Swift Package Manager cache failed")
    }

    @Test func anItemInUseIsNotCleaned() async {
        harness.spies.diskCleanup.itemsResult = .success([booted])
        await store.scan()

        store.clean("simulatorData:b")
        await harness.settle()

        #expect(store.busyIDs.isEmpty)
        #expect(harness.spies.diskCleanup.calls.contains(.clean("simulatorData:b")) == false)
    }

    // MARK: Clean selected

    @Test func theSelectionIsCleanedInOrderAsOneOperation() async throws {
        harness.spies.diskCleanup.itemsResult = .success([stale, cache, runtime])
        harness.spies.diskCleanup.sizes = ["staleDerivedData": 100, "swiftPMCache": 20]
        await store.scan()
        store.select(.safe)

        store.cleanSelected()

        #expect(store.isCleaning)
        #expect(store.busyIDs == ["staleDerivedData", "swiftPMCache"])
        try await waitUntil { store.isCleaning == false }
        #expect(store.items == [runtime])
        #expect(store.selection.isEmpty)
        #expect(store.busyIDs.isEmpty)
        #expect(store.lastResult == DiskCleanupResult(freed: 120, cleanedCount: 2, failedCount: 0))
        #expect(harness.spies.diskCleanup.calls.suffix(3) == [.clean("staleDerivedData"), .clean("swiftPMCache"), .status])
        #expect(harness.operations.latest(at: .disk)?.title == "Clean 2 places")
        #expect(harness.operations.latest(at: .disk)?.status == .succeeded)
        #expect(harness.lastActivity?.title == "Clean 2 places")
    }

    @Test func oneFailedDeleteDoesNotStopTheOthers() async throws {
        harness.spies.diskCleanup.itemsResult = .success([stale, cache])
        harness.spies.diskCleanup.sizes = ["staleDerivedData": 100, "swiftPMCache": 20]
        harness.spies.diskCleanup.cleanErrors = ["staleDerivedData": DiskCleanupError.command("rm: Permission denied")]
        await store.scan()
        store.select(.safe)

        store.cleanSelected()

        try await waitUntil { store.isCleaning == false }
        #expect(store.items == [stale])
        #expect(store.selection == ["staleDerivedData"])
        #expect(store.lastResult == DiskCleanupResult(freed: 20, cleanedCount: 1, failedCount: 1))
        #expect(harness.operations.latest(at: .disk)?.failureMessage == "DerivedData of deleted projects: rm: Permission denied")
        #expect(harness.lastActivity?.title == "Clean 2 places failed for 1 of 2")
    }

    @Test func nothingSelectedStartsNothing() async {
        harness.spies.diskCleanup.itemsResult = .success([cache])
        await store.scan()

        store.cleanSelected()
        await harness.settle()

        #expect(store.isCleaning == false)
        #expect(harness.operations.latest(at: .disk) == nil)
    }

    @Test func theResultCanBeDismissed() async throws {
        harness.spies.diskCleanup.itemsResult = .success([stale])
        await store.scan()
        store.cleanSelected()
        try await waitUntil { store.isCleaning == false }

        store.dismissResult()

        #expect(store.lastResult == nil)
    }
}
