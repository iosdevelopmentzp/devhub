import SwiftUI
import DevHubDomain
import DevHubUI

struct ScriptsSection: View {
    @Environment(ConfigActionsStore.self) private var store
    @Environment(ScriptListStore.self) private var scriptList
    @Environment(SettingsStore.self) private var settings
    @Environment(AppActions.self) private var appActions

    let scripts: [ResolvedAction]
    let ids: [String]
    let columns: Int

    @State private var dropTargetID: String?

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Space.s, alignment: .top), count: columns), alignment: .leading, spacing: Space.s) {
            ForEach(scripts) { action in
                card(action)
            }
        }
    }

    private func card(_ action: ResolvedAction) -> some View {
        ScriptCard(
            model: ScriptRowMapper.model(
                for: action,
                isRunning: store.isRunning(action.id),
                lastRun: store.lastRun(of: action.id),
                editor: settings.values.editor,
                isFavorite: scriptList.isFavorite(action.id)
            ),
            onRun: { store.request(action, item: .none, slot: Self.slot(action)) },
            onStop: { store.stop(action.id) },
            onEdit: { path in appActions.openInEditor(path: path, editor: settings.values.editor) },
            onReveal: { path in appActions.openInFinder(path: path) },
            ordering: ordering(for: action.id)
        ) {
            if let pending = store.pending(in: Self.slot(action)) {
                ConfigActionPrompt(pending: pending)
            }
            ConfigActionResultView(action: action)
        }
        .overlay {
            if dropTargetID == action.id {
                RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                    .strokeBorder(Color.accentColor, lineWidth: 2)
                    .allowsHitTesting(false)
            }
        }
        .draggable(action.id)
        .dropDestination(for: String.self) { dropped, _ in
            dropTargetID = nil
            guard let id = dropped.first, ids.contains(id) else { return false }
            scriptList.move(id, onto: action.id, among: ids)
            return true
        } isTargeted: { isTargeted in
            if isTargeted {
                dropTargetID = action.id
            } else if dropTargetID == action.id {
                dropTargetID = nil
            }
        }
    }

    private func ordering(for id: String) -> ScriptRowOrdering {
        let arranged = scriptList.arranged(ids)
        let favorites = scriptList.favorites
        let canMoveUp = ScriptListOrder.shifted(arranged, id: id, by: -1, favorites: favorites) != arranged
        let canMoveDown = ScriptListOrder.shifted(arranged, id: id, by: 1, favorites: favorites) != arranged
        return ScriptRowOrdering(
            onToggleFavorite: { scriptList.toggleFavorite(id, among: ids) },
            onMoveUp: canMoveUp ? { scriptList.shift(id, by: -1, among: ids) } : nil,
            onMoveDown: canMoveDown ? { scriptList.shift(id, by: 1, among: ids) } : nil
        )
    }

    static func slot(_ action: ResolvedAction) -> String {
        "home.scripts:\(action.id)"
    }
}

#Preview {
    ScrollView {
        ScriptsSection(scripts: [], ids: [], columns: 2)
            .padding(Space.gutter)
    }
    .previewEnvironment()
}
