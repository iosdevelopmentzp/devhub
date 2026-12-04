import Foundation
import DevHubDomain
import DevHubUI

struct DiskCleanupRowModel: Identifiable, Equatable {
    let id: DiskCleanupItem.ID
    var icon: String
    var iconTint: Tint
    var title: String
    var detail: String
    var tags: [TagModel]
    var sizeText: String?
    var isMeasuring: Bool
    var isBusy: Bool
    var selection: SelectionBoxState
    var canSelect: Bool
    var selectHint: String
    var canDelete: Bool
    var deleteIcon: String
    var deleteTitle: String
    var deleteHint: String
    var confirmTitle: String
    var confirmAction: String
    var warnings: [String]
    var path: String?

    static let preview = DiskCleanupRowModel(
        id: "staleDerivedData",
        icon: "hammer.circle",
        iconTint: .green,
        title: "DerivedData of deleted projects",
        detail: "4 folders whose project is gone",
        tags: [TagModel("not needed", tint: .green)],
        sizeText: "12.4 GB",
        isMeasuring: false,
        isBusy: false,
        selection: .on,
        canSelect: true,
        selectHint: "Take out of the selection",
        canDelete: true,
        deleteIcon: "trash",
        deleteTitle: "Delete…",
        deleteHint: "rm -rf 4 folders",
        confirmTitle: "Delete DerivedData of deleted projects (12.4 GB)?",
        confirmAction: "Delete",
        warnings: [DiskCleanupText.permanent],
        path: "/Users/alex/Library/Developer/Xcode/DerivedData/OldApp-abc"
    )
}
