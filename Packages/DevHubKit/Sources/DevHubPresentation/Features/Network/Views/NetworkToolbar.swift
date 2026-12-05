import SwiftUI
import DevHubDomain
import DevHubUI

struct NetworkToolbar: View {
    @Environment(NetworkStore.self) private var network
    @Environment(SimulatorsStore.self) private var simulators
    @Environment(ConfigActionsStore.self) private var configActions

    let shownCount: Int

    var body: some View {
        @Bindable var network = network
        let model = model
        return ScreenToolbar {
            SegmentedTabs(
                selection: $network.filter,
                items: model.filters.map { SegmentedTabItem(id: $0.id, title: $0.title) },
                style: .track
            )
            .fixedSize()
            .hint("Failed: status 400 or more, or an error. Slow: longer than 1 s.")
            countLabel(model)
        } trailing: {
            TabSearchField()
            HStack(spacing: 2) {
                ToggleIconButton(systemImage: "pause.fill", help: model.pauseHint, isOn: model.isPaused, action: togglePause)
                IconButton(systemImage: "trash", help: "Clear the list") {
                    network.clear()
                }
                .disabled(model.canClear == false)
                moreMenu
            }
        }
    }

    private func countLabel(_ model: NetworkToolbarModel) -> some View {
        HStack(spacing: Space.xs) {
            Text(model.countText)
                .font(Typo.meta)
                .monospacedDigit()
                .foregroundStyle(.secondary)
            if let pending = model.pendingText {
                Text(pending)
                    .font(Typo.meta.weight(.medium))
                    .foregroundStyle(Tint.orange.color)
                    .hint("New requests wait while the list is paused")
            }
        }
        .fixedSize()
    }

    @ViewBuilder
    private var moreMenu: some View {
        let items = ConfigActionItemMapper.models(for: configActions.actions(for: .networkToolbar), isRunning: configActions.isRunning)
        if items.isEmpty == false {
            OverflowMenu {
                ForEach(items) { item in
                    Button(item.title, systemImage: item.systemImage) {
                        configActions.request(id: item.id, item: actionContext, slot: Placement.networkToolbar.slot)
                    }
                    .disabled(item.isEnabled == false)
                }
            }
        }
    }

    private func togglePause() {
        network.isPaused.toggle()
    }

    private var actionContext: ActionItemContext {
        ActionItemContext(simulatorUDID: network.selectedUDID, simulatorName: network.selectedUDID.flatMap(simulators.simulator(id:))?.name)
    }

    private var model: NetworkToolbarModel {
        NetworkToolbarMapper.model(
            isPaused: network.isPaused,
            pendingCount: network.pendingCount,
            shownCount: shownCount,
            totalCount: network.allRequests.count
        )
    }
}

#Preview {
    NetworkToolbar(shownCount: 0)
        .previewEnvironment()
}
