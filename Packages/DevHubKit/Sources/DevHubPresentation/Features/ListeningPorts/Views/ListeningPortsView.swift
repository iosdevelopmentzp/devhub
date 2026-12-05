import SwiftUI
import DevHubDomain
import DevHubUI

struct ListeningPortsView: View {
    @Environment(ProjectSession.self) private var session
    @Environment(ListeningPortsStore.self) private var store
    @Environment(AppActions.self) private var appActions
    @Environment(Toaster.self) private var toaster
    @Environment(\.panelOpenCount) private var openCount

    @State private var confirmingID: ListeningPort.ID?

    var body: some View {
        let visible = store.rows.filter { session.matchesSearch($0.searchText) }
        VStack(spacing: 0) {
            ListeningPortsToolbar(
                countText: ListeningPortRowMapper.countText(visible: visible.count, total: store.rows.count),
                isLoading: store.isLoading
            ) {
                Task { await store.refresh() }
            }
            Divider()
            list(visible)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Theme.surface)
        .animation(Motion.fold, value: confirmingID)
        .animation(Motion.fold, value: store.forceStopIDs)
        .task(id: openCount) {
            await store.refresh()
        }
    }

    private func list(_ visible: [ListeningPortRowModel]) -> some View {
        ListState(
            failure: store.failure.map { ListMessage.failure("Cannot read the open ports", description: $0) { Task { await store.refresh() } } },
            isLoading: store.hasLoaded == false,
            loadingTitle: "Reading the open ports…",
            empty: store.rows.isEmpty ? ListMessage("No open ports", systemImage: "network.slash", description: "No process of your user listens on a TCP port.") : nil,
            noResultsFor: visible.isEmpty ? session.searchText : nil
        ) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(visible) { model in
                        row(model)
                        Divider()
                            .padding(.leading, 56)
                    }
                }
                .padding(.bottom, Space.s)
            }
        }
    }

    private func row(_ model: ListeningPortRowModel) -> some View {
        ListeningPortRow(
            model: model,
            isConfirming: confirmingID == model.id,
            onOpen: { appActions.open(URL(string: model.link)) },
            onCopyAddress: { toaster.copy(model.link, label: "Address") },
            onCopyPID: { toaster.copy(model.pid, label: "PID") },
            onRequestStop: { confirmingID = model.id },
            onCancel: { confirmingID = nil },
            onConfirm: {
                confirmingID = nil
                store.stop(model.id)
            },
            onForceStop: { store.forceStop(model.id) },
            onDismissForceStop: { store.dismissForceStop(model.id) }
        )
    }
}

#Preview {
    ListeningPortsView()
        .previewEnvironment()
}
