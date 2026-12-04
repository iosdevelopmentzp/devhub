import Foundation
import DevHubDomain
import DevHubUI

enum DiskSelectionMapper {
    static func model(
        items: [DiskCleanupItem],
        sizes: [DiskCleanupItem.ID: Int64],
        selection: Set<DiskCleanupItem.ID>,
        progress: DiskCleanupProgress?,
        isXcodeRunning: Bool
    ) -> DiskSelectionModel {
        let selected = items.filter { selection.contains($0.id) }
        let total = DiskCleanupPolicy.totalSize(of: selected, sizes: sizes)
        let places = CountText.count(selected.count, "place")
        let size = total > 0 ? ByteFormat.text(total) : nil
        return DiskSelectionModel(
            summary: selected.isEmpty ? "Nothing selected" : ["\(selected.count) selected", size].compactMap { $0 }.joined(separator: " · "),
            canClean: selected.isEmpty == false && progress == nil,
            cleanHint: selected.isEmpty ? "Select what to delete first" : "Deletes the selected \(places) for good, not to the Trash",
            confirmTitle: "Delete \(places)\(size.map { " (\($0))" } ?? "")?",
            warnings: warnings(for: selected, isXcodeRunning: isXcodeRunning),
            progressText: progress.map { "Deleting \($0.done + 1) of \($0.total): \($0.title)" }
        )
    }

    static func warnings(for selected: [DiskCleanupItem], isXcodeRunning: Bool) -> [String] {
        let kinds = DiskCleanupKind.allCases.filter { kind in selected.contains { $0.kind == kind } }
        let own = kinds.flatMap { kind in
            DiskCleanupText.warnings(for: kind).map { "\(label(for: kind, in: selected)): \($0)" }
        }
        let xcode = isXcodeRunning && kinds.contains(where: DiskCleanupPolicy.usesXcode) ? [DiskCleanupText.xcodeOpen] : []
        return own + xcode + [DiskCleanupText.permanent]
    }

    private static func label(for kind: DiskCleanupKind, in selected: [DiskCleanupItem]) -> String {
        if DiskCleanupPolicy.isListedOneByOne(kind) { return DiskCleanupText.groupTitle(for: kind) }
        return selected.first { $0.kind == kind }.map(DiskCleanupText.title(for:)) ?? kind.rawValue
    }
}
