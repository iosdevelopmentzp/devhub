import Foundation
import DevHubUI

struct DiskVolumeModel: Equatable {
    var title: String
    var capacityText: String?
    var foundText: String?
    var foundCaption: String
    var isScanning: Bool
    var canScan: Bool
    var segments: [DiskUsageSegmentModel]

    static let preview = DiskVolumeModel(
        title: "Macintosh HD",
        capacityText: "212 GB free of 995 GB",
        foundText: "58.2 GB",
        foundCaption: "found in 23 places",
        isScanning: false,
        canScan: true,
        segments: [
            DiskUsageSegmentModel(id: "other", title: "Other files", valueText: "724 GB", fraction: 0.73, tint: .gray),
            DiskUsageSegmentModel(id: "found", title: "Can be cleaned", valueText: "34.8 GB", fraction: 0.035, tint: .orange),
            DiskUsageSegmentModel(id: "selected", title: "Selected", valueText: "23.4 GB", fraction: 0.024, tint: .green),
        ]
    )
}
