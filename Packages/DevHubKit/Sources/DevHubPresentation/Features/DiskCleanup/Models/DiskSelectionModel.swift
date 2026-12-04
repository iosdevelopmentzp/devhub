import Foundation

struct DiskSelectionModel: Equatable {
    var summary: String
    var canClean: Bool
    var cleanHint: String
    var confirmTitle: String
    var warnings: [String]
    var progressText: String?

    static let preview = DiskSelectionModel(
        summary: "6 selected · 23.4 GB",
        canClean: true,
        cleanHint: "Deletes the selected places for good, not to the Trash",
        confirmTitle: "Delete 6 places (23.4 GB)?",
        warnings: ["This cannot be undone. Nothing goes to the Trash."],
        progressText: nil
    )
}
