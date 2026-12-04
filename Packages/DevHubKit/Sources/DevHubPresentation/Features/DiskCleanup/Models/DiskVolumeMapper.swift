import Foundation
import DevHubDomain
import DevHubUI

enum DiskVolumeMapper {
    static func model(
        volume: DiskVolume?,
        items: [DiskCleanupItem],
        sizes: [DiskCleanupItem.ID: Int64],
        selection: Set<DiskCleanupItem.ID>,
        measuringCount: Int,
        isScanning: Bool,
        hasScanned: Bool,
        isCleaning: Bool
    ) -> DiskVolumeModel {
        let found = DiskCleanupPolicy.totalSize(of: items, sizes: sizes)
        let selected = DiskCleanupPolicy.totalSize(of: items.filter { selection.contains($0.id) }, sizes: sizes)
        return DiskVolumeModel(
            title: volume?.name ?? "Disk",
            capacityText: volume.map { "\(ByteFormat.text($0.available)) free of \(ByteFormat.text($0.total))" },
            foundText: found > 0 ? ByteFormat.text(found) : nil,
            foundCaption: caption(found: found, count: items.count, measuringCount: measuringCount, isScanning: isScanning, hasScanned: hasScanned),
            isScanning: isScanning,
            canScan: isScanning == false && isCleaning == false,
            segments: volume.map { segments(volume: $0, found: found, selected: selected) } ?? []
        )
    }

    static func segments(volume: DiskVolume, found: Int64, selected: Int64) -> [DiskUsageSegmentModel] {
        guard volume.total > 0 else { return [] }
        let unselected = max(found - selected, 0)
        let other = max(volume.used - found, 0)
        let segment = { (id: String, title: String, value: Int64, tint: Tint) in
            DiskUsageSegmentModel(id: id, title: title, valueText: ByteFormat.text(value), fraction: min(Double(value) / Double(volume.total), 1), tint: tint)
        }
        return [
            segment("other", "Other files", other, .gray),
            segment("found", "Can be cleaned", unselected, .orange),
            segment("selected", "Selected", selected, .green),
        ]
    }

    private static func caption(found: Int64, count: Int, measuringCount: Int, isScanning: Bool, hasScanned: Bool) -> String {
        guard hasScanned else { return isScanning ? "Reading the folders…" : "Not scanned" }
        if measuringCount > 0 { return "Measuring, \(measuringCount) of \(count) left…" }
        guard found > 0 else { return "Nothing to clean" }
        return "found in \(CountText.count(count, "place"))"
    }
}
