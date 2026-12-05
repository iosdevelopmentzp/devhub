import SwiftUI
import DevHubDomain
import DevHubUI

struct QuickActionsSection: View {
    @Environment(ConfigActionsStore.self) private var store
    @Environment(AppActions.self) private var appActions

    let tiles: [QuickActionTileModel]
    let columns: Int

    static let slot = "home.quickActions"

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            if tiles.isEmpty == false {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Space.s), count: columns), spacing: Space.s) {
                    ForEach(tiles) { tile in
                        QuickActionTile(model: tile) {
                            perform(tile.id)
                        }
                    }
                }
            }
            ConfigActionResults(placement: .homeQuickActions, slot: Self.slot)
        }
    }

    private func perform(_ id: String) {
        switch store.actions(for: .homeQuickActions).first(where: { $0.id == id }) {
        case let .builtin(builtin):
            appActions.perform(builtin)
        case let .config(action):
            store.request(action, item: .none, slot: Self.slot)
        case nil:
            break
        }
    }
}

#Preview {
    QuickActionsSection(tiles: [.preview], columns: 4)
        .padding()
        .previewEnvironment()
}
