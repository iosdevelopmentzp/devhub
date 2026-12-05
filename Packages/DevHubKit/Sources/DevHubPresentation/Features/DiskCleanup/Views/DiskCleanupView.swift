import SwiftUI
import DevHubDomain
import DevHubUI

struct DiskCleanupView: View {
    @Environment(ProjectSession.self) private var session
    @Environment(DiskCleanupStore.self) private var store
    @Environment(AppActions.self) private var appActions
    @Environment(Toaster.self) private var toaster
    @Environment(\.panelOpenCount) private var openCount

    @State private var confirmingID: DiskCleanupItem.ID?
    @State private var isConfirmingClean = false
    @State private var expandedGroups: Set<DiskCleanupKind> = []

    var body: some View {
        VStack(spacing: 0) {
            DiskVolumeCard(model: volume) {
                Task { await store.scan() }
            }
            .padding(.horizontal, Space.gutter)
            .padding(.vertical, Space.m)
            notices
            Divider()
            DiskListToolbar(onSelect: store.select)
            Divider()
            list
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            Divider()
            DiskSelectionBar(
                model: DiskSelectionMapper.model(items: store.items, sizes: store.sizes, selection: store.selection, progress: store.progress, isXcodeRunning: store.status.isXcodeRunning),
                isConfirming: isConfirmingClean,
                onRequestClean: {
                    confirmingID = nil
                    isConfirmingClean = true
                },
                onCancel: { isConfirmingClean = false },
                onConfirm: {
                    isConfirmingClean = false
                    store.cleanSelected()
                }
            )
        }
        .background(Theme.surface)
        .animation(Motion.fold, value: confirmingID)
        .animation(Motion.fold, value: isConfirmingClean)
        .animation(Motion.fold, value: expandedGroups)
        .task(id: openCount) {
            await store.open()
        }
    }

    private var volume: DiskVolumeModel {
        DiskVolumeMapper.model(
            volume: store.status.volume,
            items: store.items,
            sizes: store.sizes,
            selection: store.selection,
            measuringCount: store.measuringIDs.count,
            isScanning: store.isScanning,
            hasScanned: store.hasScanned,
            isCleaning: store.isCleaning
        )
    }

    private var sections: [DiskCleanupSectionModel] {
        let visible = store.items.filter { session.matchesSearch(DiskCleanupText.title(for: $0), DiskCleanupText.detail(for: $0)) }
        return DiskCleanupMapper.sections(
            items: visible,
            sizes: store.sizes,
            measuringIDs: store.measuringIDs,
            busyIDs: store.busyIDs,
            selection: store.selection,
            isXcodeRunning: store.status.isXcodeRunning
        )
    }

    private var isSearching: Bool {
        session.searchText.isEmpty == false
    }

    @ViewBuilder
    private var notices: some View {
        if let result = store.lastResult {
            NoticeBar(
                DiskCleanupText.result(result),
                systemImage: result.failedCount > 0 ? "exclamationmark.triangle.fill" : "checkmark.circle.fill",
                tint: result.failedCount > 0 ? .orange : .green,
                actionTitle: "OK",
                action: store.dismissResult
            )
        }
        if store.status.isXcodeRunning {
            NoticeBar(
                "Xcode is open. Wait for a running build to end before you delete DerivedData or the Xcode caches.",
                systemImage: "info.circle.fill",
                tint: .orange,
                actionTitle: nil,
                action: nil
            )
        }
    }

    private var list: some View {
        let sections = sections
        return ListState(
            failure: store.failure.map { ListMessage.failure("Cannot read the disk usage", description: $0) { Task { await store.scan() } } },
            isLoading: store.hasScanned == false,
            loadingTitle: "Reading the folders…",
            empty: store.items.isEmpty ? ListMessage("Nothing to clean", systemImage: "sparkles", description: "DevHub found no Xcode, simulator or package manager files to delete.") : nil,
            noResultsFor: sections.isEmpty ? session.searchText : nil
        ) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(sections) { section in
                        ListSectionHeader(section.title, detail: section.totalText)
                        ForEach(section.entries) { entry in
                            entryView(entry)
                            Divider()
                                .padding(.leading, 56)
                        }
                    }
                }
                .padding(.bottom, Space.s)
            }
        }
    }

    @ViewBuilder
    private func entryView(_ entry: DiskCleanupEntryModel) -> some View {
        switch entry {
        case .row(let row):
            rowView(row, isNested: false)
        case .group(let group):
            let isExpanded = isSearching || expandedGroups.contains(group.id)
            DiskCleanupGroupHeader(
                model: group,
                isExpanded: isExpanded,
                onSelect: { store.setSelected(group.selectableIDs, group.selection != .on) },
                onToggleExpanded: { toggleExpanded(group.id) }
            )
            if isExpanded {
                ForEach(group.rows) { row in
                    Divider()
                        .padding(.leading, 80)
                    rowView(row, isNested: true)
                }
            }
        }
    }

    private func rowView(_ row: DiskCleanupRowModel, isNested: Bool) -> some View {
        DiskCleanupRow(
            model: row,
            isNested: isNested,
            isConfirming: confirmingID == row.id,
            onToggle: { store.toggle(row.id) },
            onReveal: { appActions.revealInFinder(path: $0) },
            onCopyPath: { toaster.copy($0, label: "Path") },
            onRequestDelete: {
                isConfirmingClean = false
                confirmingID = row.id
            },
            onCancel: { confirmingID = nil },
            onConfirm: {
                confirmingID = nil
                store.clean(row.id)
            }
        )
    }

    private func toggleExpanded(_ kind: DiskCleanupKind) {
        if expandedGroups.contains(kind) {
            expandedGroups.remove(kind)
        } else {
            expandedGroups.insert(kind)
        }
    }
}

#Preview {
    DiskCleanupView()
        .previewEnvironment()
}
