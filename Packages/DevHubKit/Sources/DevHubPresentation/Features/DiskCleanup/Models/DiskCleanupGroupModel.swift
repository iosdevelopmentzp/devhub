import Foundation
import DevHubDomain
import DevHubUI

struct DiskCleanupGroupModel: Identifiable, Equatable {
    let id: DiskCleanupKind
    var icon: String
    var iconTint: Tint
    var title: String
    var summary: String
    var tags: [TagModel]
    var selection: SelectionBoxState
    var canSelect: Bool
    var selectHint: String
    var selectableIDs: [DiskCleanupItem.ID]
    var rows: [DiskCleanupRowModel]

    static let preview = DiskCleanupGroupModel(
        id: .derivedData,
        icon: "hammer",
        iconTint: .blue,
        title: "DerivedData by project",
        summary: "2 projects · 10.4 GB",
        tags: [TagModel("rebuilt when needed", tint: .secondary)],
        selection: .mixed,
        canSelect: true,
        selectHint: "Select all 2",
        selectableIDs: ["a", "b"],
        rows: [.preview]
    )
}
