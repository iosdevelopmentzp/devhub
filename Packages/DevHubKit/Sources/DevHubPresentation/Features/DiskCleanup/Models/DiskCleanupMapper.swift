import Foundation
import DevHubDomain
import DevHubUI

enum DiskCleanupMapper {
    static func sections(
        items: [DiskCleanupItem],
        sizes: [DiskCleanupItem.ID: Int64],
        measuringIDs: Set<DiskCleanupItem.ID>,
        busyIDs: Set<DiskCleanupItem.ID>,
        selection: Set<DiskCleanupItem.ID>,
        isXcodeRunning: Bool
    ) -> [DiskCleanupSectionModel] {
        let row = { (item: DiskCleanupItem, showsSafety: Bool) in
            Self.row(
                for: item,
                size: sizes[item.id] ?? item.size,
                isMeasuring: measuringIDs.contains(item.id),
                isBusy: busyIDs.contains(item.id),
                isSelected: selection.contains(item.id),
                isXcodeRunning: isXcodeRunning,
                showsSafety: showsSafety
            )
        }
        return DiskCleanupArea.allCases.compactMap { area in
            let inArea = items.filter { DiskCleanupPolicy.area(of: $0.kind) == area }
            guard inArea.isEmpty == false else { return nil }
            let entries = DiskCleanupKind.allCases.flatMap { kind -> [DiskCleanupEntryModel] in
                let ofKind = inArea.filter { $0.kind == kind }
                guard ofKind.isEmpty == false else { return [] }
                guard DiskCleanupPolicy.isListedOneByOne(kind) else { return ofKind.map { .row(row($0, true)) } }
                let sorted = sortedBySize(ofKind, sizes: sizes)
                return [.group(group(kind, items: sorted, sizes: sizes, rows: sorted.map { row($0, false) }))]
            }
            let total = DiskCleanupPolicy.totalSize(of: inArea, sizes: sizes)
            return DiskCleanupSectionModel(id: area, title: DiskCleanupText.areaTitle(for: area), totalText: total > 0 ? ByteFormat.text(total) : nil, entries: entries)
        }
    }

    static func row(
        for item: DiskCleanupItem,
        size: Int64?,
        isMeasuring: Bool,
        isBusy: Bool,
        isSelected: Bool,
        isXcodeRunning: Bool,
        showsSafety: Bool
    ) -> DiskCleanupRowModel {
        let sizeText = size.map(ByteFormat.text)
        let canClean = DiskCleanupPolicy.canClean(item) && isBusy == false
        let erases = item.kind == .simulatorData
        let command = DiskCleanupText.command(for: item)
        return DiskCleanupRowModel(
            id: item.id,
            icon: icon(for: item.kind),
            iconTint: tint(for: DiskCleanupPolicy.safety(of: item.kind)),
            title: DiskCleanupText.title(for: item),
            detail: DiskCleanupText.detail(for: item),
            tags: (showsSafety ? [safetyTag(for: item.kind)] : []) + (item.isInUse ? [TagModel("booted", tint: .orange, hint: "Shut the simulator down to erase it.")] : []),
            sizeText: sizeText,
            isMeasuring: isMeasuring,
            isBusy: isBusy,
            selection: isSelected ? .on : .off,
            canSelect: canClean,
            selectHint: selectHint(for: item, isSelected: isSelected),
            canDelete: canClean,
            deleteIcon: erases ? "eraser" : "trash",
            deleteTitle: erases ? "Erase…" : "Delete…",
            deleteHint: erases ? "Erases every app and its data: \(command)" : "Deletes for good, not to the Trash: \(command)",
            confirmTitle: "\(DiskCleanupText.operationTitle(for: item))\(sizeText.map { " (\($0))" } ?? "")?",
            confirmAction: erases ? "Erase" : "Delete",
            warnings: warnings(for: [item.kind], isXcodeRunning: isXcodeRunning),
            path: item.paths.first
        )
    }

    static func warnings(for kinds: [DiskCleanupKind], isXcodeRunning: Bool) -> [String] {
        let own = kinds.flatMap(DiskCleanupText.warnings(for:))
        let xcode = isXcodeRunning && kinds.contains(where: DiskCleanupPolicy.usesXcode) ? [DiskCleanupText.xcodeOpen] : []
        return own + xcode + [DiskCleanupText.permanent]
    }

    static func safetyTag(for kind: DiskCleanupKind) -> TagModel {
        switch DiskCleanupPolicy.safety(of: kind) {
        case .leftover:
            TagModel("not needed", tint: .green, hint: "Nothing uses these files.")
        case .regenerated:
            TagModel("rebuilt when needed", tint: .secondary, hint: "The tool makes or downloads these files again when it needs them.")
        case .review:
            TagModel("check first", tint: .orange, hint: "You lose something that does not come back by itself. Read the warning before you delete.")
        }
    }

    static func icon(for kind: DiskCleanupKind) -> String {
        switch kind {
        case .staleDerivedData: "hammer.circle"
        case .derivedData: "hammer"
        case .sharedBuildCaches: "square.stack.3d.up"
        case .documentationCache: "book"
        case .xcodeCache: "wrench.and.screwdriver"
        case .deviceSupport: "cable.connector"
        case .archives: "archivebox"
        case .unavailableSimulators: "iphone.slash"
        case .previewSimulators: "rectangle.on.rectangle"
        case .testSimulators: "checkmark.diamond"
        case .simulatorLogs: "doc.text"
        case .simulatorData: "iphone"
        case .simulatorRuntime: "iphone.gen3"
        case .swiftPMCache: "shippingbox"
        case .cocoaPodsCache: "cube.box"
        case .carthageCache: "cart"
        case .homebrewCache: "mug"
        case .npmCache, .yarnCache, .pipCache, .gradleCache, .goBuildCache: "shippingbox"
        }
    }

    private static func group(_ kind: DiskCleanupKind, items: [DiskCleanupItem], sizes: [DiskCleanupItem.ID: Int64], rows: [DiskCleanupRowModel]) -> DiskCleanupGroupModel {
        let total = DiskCleanupPolicy.totalSize(of: items, sizes: sizes)
        let count = CountText.count(items.count, DiskCleanupText.groupNoun(for: kind))
        let selectable = rows.filter(\.canSelect)
        let selected = selectable.filter { $0.selection == .on }
        let state: SelectionBoxState = selected.isEmpty ? .off : selected.count == selectable.count ? .on : .mixed
        return DiskCleanupGroupModel(
            id: kind,
            icon: icon(for: kind),
            iconTint: tint(for: DiskCleanupPolicy.safety(of: kind)),
            title: DiskCleanupText.groupTitle(for: kind),
            summary: total > 0 ? "\(count) · \(ByteFormat.text(total))" : count,
            tags: [safetyTag(for: kind)],
            selection: state,
            canSelect: selectable.isEmpty == false,
            selectHint: groupSelectHint(state: state, count: selectable.count),
            selectableIDs: selectable.map(\.id),
            rows: rows
        )
    }

    private static func sortedBySize(_ items: [DiskCleanupItem], sizes: [DiskCleanupItem.ID: Int64]) -> [DiskCleanupItem] {
        items.sorted { lhs, rhs in
            let left = sizes[lhs.id] ?? lhs.size ?? -1
            let right = sizes[rhs.id] ?? rhs.size ?? -1
            if left != right { return left > right }
            return DiskCleanupText.title(for: lhs).localizedStandardCompare(DiskCleanupText.title(for: rhs)) == .orderedAscending
        }
    }

    private static func tint(for safety: DiskCleanupSafety) -> Tint {
        switch safety {
        case .leftover: .green
        case .regenerated: .blue
        case .review: .orange
        }
    }

    private static func selectHint(for item: DiskCleanupItem, isSelected: Bool) -> String {
        guard DiskCleanupPolicy.canClean(item) else { return "A booted simulator cannot be erased. Shut it down first." }
        return isSelected ? "Take out of the selection" : "Add to the selection"
    }

    private static func groupSelectHint(state: SelectionBoxState, count: Int) -> String {
        guard count > 0 else { return "Nothing here can be cleaned now" }
        return state == .on ? "Take all \(count) out of the selection" : "Select all \(count)"
    }
}
