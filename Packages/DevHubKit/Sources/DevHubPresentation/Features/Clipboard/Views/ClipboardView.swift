import SwiftUI
import DevHubDomain
import DevHubUI

struct ClipboardView: View {
    @Environment(ProjectSession.self) private var session
    @Environment(ClipboardStore.self) private var store
    @Environment(Toaster.self) private var toaster
    @Environment(\.panelOpenCount) private var openCount

    @State private var namingID: ClipboardItem.ID?
    @State private var name = ""
    @State private var confirmingDeleteID: ClipboardItem.ID?
    @State private var isConfirmingClear = false

    var body: some View {
        Group {
            if store.settings.wasTurnedOn {
                history
            } else {
                EmptyStateView(message: ListMessage(ClipboardText.offTitle, systemImage: "doc.on.clipboard", description: ClipboardText.offDescription, actionTitle: ClipboardText.turnOn) {
                    Task { await store.turnOn() }
                })
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.surface)
        .animation(Motion.fold, value: isConfirmingClear)
        .animation(Motion.fold, value: namingID)
        .animation(Motion.fold, value: confirmingDeleteID)
        .task {
            await store.start()
        }
        .task(id: openCount) {
            await store.refreshRunningApps()
        }
    }

    private var history: some View {
        @Bindable var store = store
        let sections = store.sections(query: session.searchText, now: .now)
        let shown = sections.reduce(0) { $0 + $1.rows.count }
        return VStack(spacing: 0) {
            ClipboardToolbar(
                kind: $store.kind,
                countText: ClipboardText.count(shown: shown, total: store.items.count),
                isRecording: store.settings.isRecording,
                canClear: store.unpinnedCount > 0,
                settings: store.settings,
                runningApps: store.runningApps,
                onToggleRecording: { store.setRecording(store.settings.isRecording == false) },
                onClear: { isConfirmingClear = true },
                onKeepDays: { days in Task { await store.setKeepDays(days) } },
                onMemoryOnly: { isOn in Task { await store.setMemoryOnly(isOn) } },
                onIgnore: store.ignore,
                onStopIgnoring: store.stopIgnoring
            )
            Divider()
            if isConfirmingClear {
                InlineConfirmation(
                    ClipboardText.clearTitle(count: store.unpinnedCount),
                    confirmTitle: "Clear",
                    confirmRole: .destructive,
                    onCancel: { isConfirmingClear = false },
                    onConfirm: {
                        isConfirmingClear = false
                        Task { await store.clear() }
                    }
                )
                .padding(.horizontal, Space.gutter)
                .padding(.vertical, Space.s)
            }
            if let notice = store.skippedNotice {
                NoticeBar(notice, systemImage: "eye.slash", tint: .orange, actionTitle: "OK", action: store.dismissSkipped)
            }
            list(sections)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func list(_ sections: [ClipboardSectionModel]) -> some View {
        ListState(
            failure: nil,
            isLoading: store.isLoaded == false,
            loadingTitle: "Reading the clipboard history…",
            empty: store.items.isEmpty ? ListMessage(ClipboardText.emptyTitle, systemImage: "doc.on.clipboard", description: ClipboardText.emptyDescription) : nil,
            noResultsFor: sections.isEmpty && store.items.isEmpty == false ? session.searchText : nil
        ) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(sections) { section in
                        ListSectionHeader(section.title, detail: "\(section.rows.count)")
                        ForEach(section.rows) { row in
                            rowView(row)
                            Divider()
                                .padding(.leading, 56)
                        }
                    }
                }
                .padding(.bottom, Space.s)
            }
        }
    }

    private func rowView(_ row: ClipboardRowModel) -> some View {
        ClipboardRow(
            model: row,
            isNaming: namingID == row.id,
            name: $name,
            isConfirmingDelete: confirmingDeleteID == row.id,
            cachedThumbnail: row.kind == .image ? store.cachedThumbnail(for: row.id) : nil,
            loadThumbnail: store.thumbnail,
            onCopy: { copy(row.id) },
            onPin: { togglePin(row) },
            onRename: { startNaming(row) },
            onConfirmPin: {
                namingID = nil
                Task { await store.pin(row.id, name: name) }
            },
            onCancel: {
                namingID = nil
                confirmingDeleteID = nil
            },
            onDelete: { delete(row) },
            onConfirmDelete: {
                confirmingDeleteID = nil
                Task { await store.delete(row.id) }
            }
        )
    }

    private func copy(_ id: ClipboardItem.ID) {
        Task {
            guard await store.copy(id) else { return }
            toaster.show(ClipboardText.copied)
        }
    }

    private func togglePin(_ row: ClipboardRowModel) {
        guard row.isPinned else {
            startNaming(row)
            return
        }
        Task { await store.unpin(row.id) }
    }

    private func startNaming(_ row: ClipboardRowModel) {
        confirmingDeleteID = nil
        name = row.name ?? ""
        namingID = row.id
    }

    private func delete(_ row: ClipboardRowModel) {
        guard row.confirmsDelete else {
            Task { await store.delete(row.id) }
            return
        }
        namingID = nil
        confirmingDeleteID = row.id
    }
}

#Preview {
    ClipboardView()
        .previewEnvironment()
}
