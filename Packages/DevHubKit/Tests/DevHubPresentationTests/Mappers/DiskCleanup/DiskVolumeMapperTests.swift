import DevHubDomain
import DevHubUI
import Foundation
import Testing
@testable import DevHubPresentation

@Suite struct DiskVolumeMapperTests {
    private let volume = DiskVolume(name: "Macintosh HD", total: 1000, available: 300)
    private let items = [
        DiskCleanupItem(id: "a", kind: .staleDerivedData, size: 100),
        DiskCleanupItem(id: "b", kind: .swiftPMCache),
    ]

    private func makeModel(
        volume: DiskVolume?,
        sizes: [DiskCleanupItem.ID: Int64] = [:],
        selection: Set<DiskCleanupItem.ID> = [],
        measuringCount: Int = 0,
        isScanning: Bool = false,
        hasScanned: Bool = true,
        isCleaning: Bool = false
    ) -> DiskVolumeModel {
        DiskVolumeMapper.model(volume: volume, items: items, sizes: sizes, selection: selection, measuringCount: measuringCount, isScanning: isScanning, hasScanned: hasScanned, isCleaning: isCleaning)
    }

    @Test func theBarSplitsTheUsedSpaceIntoOtherFoundAndSelected() {
        let model = makeModel(volume: volume, sizes: ["b": 50], selection: ["a"])

        #expect(model.title == "Macintosh HD")
        #expect(model.capacityText != nil)
        #expect(model.foundText != nil)
        #expect(model.foundCaption == "found in 2 places")
        #expect(model.segments.map(\.id) == ["other", "found", "selected"])
        #expect(model.segments.map(\.fraction) == [0.55, 0.05, 0.1])
        #expect(model.segments.map(\.tint) == [.gray, .orange, .green])
    }

    @Test func withoutAVolumeThereIsNoBar() {
        let model = makeModel(volume: nil)

        #expect(model.title == "Disk")
        #expect(model.capacityText == nil)
        #expect(model.segments.isEmpty)
    }

    @Test func theCaptionFollowsTheScan() {
        #expect(makeModel(volume: volume, isScanning: true, hasScanned: false).foundCaption == "Reading the folders…")
        #expect(makeModel(volume: volume, hasScanned: false).foundCaption == "Not scanned")
        #expect(makeModel(volume: volume, measuringCount: 1, isScanning: true).foundCaption == "Measuring, 1 of 2 left…")
        #expect(DiskVolumeMapper.model(volume: volume, items: [], sizes: [:], selection: [], measuringCount: 0, isScanning: false, hasScanned: true, isCleaning: false).foundCaption == "Nothing to clean")
    }

    @Test func aScanCannotStartDuringAScanOrAClean() {
        #expect(makeModel(volume: volume).canScan)
        #expect(makeModel(volume: volume, isScanning: true).canScan == false)
        #expect(makeModel(volume: volume, isCleaning: true).canScan == false)
    }

    @Test func foundFilesLargerThanTheUsedSpaceDoNotGoBelowZero() {
        let segments = DiskVolumeMapper.segments(volume: DiskVolume(name: nil, total: 1000, available: 950), found: 200, selected: 300)

        #expect(segments.map(\.fraction) == [0, 0, 0.3])
        #expect(DiskVolumeMapper.segments(volume: DiskVolume(name: nil, total: 0, available: 0), found: 1, selected: 0).isEmpty)
    }
}
