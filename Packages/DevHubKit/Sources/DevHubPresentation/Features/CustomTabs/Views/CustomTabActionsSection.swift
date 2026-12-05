import SwiftUI
import DevHubDomain
import DevHubUI

struct CustomTabActionsSection: View {
    @Environment(ProjectSession.self) private var session
    @Environment(ConfigActionsStore.self) private var store
    @Environment(SettingsStore.self) private var settings
    @Environment(AppActions.self) private var appActions
    @Environment(BuildStore.self) private var build
    @Environment(\.codeHostWords) private var words

    let title: String
    let actions: [CatalogAction]
    let missing: [String]
    let slot: String
    let item: ActionItemContext
    let width: CGFloat

    var body: some View {
        let shown = actions.filter(matches)
        let tiles = shown.filter { $0.resolved == nil }.map(tileModel)
        let scripts = shown.compactMap(\.resolved)
        VStack(alignment: .leading, spacing: Space.s) {
            SectionHeader(title, count: shown.isEmpty ? nil : "\(shown.count)")
            ForEach(missing, id: \.self) { id in
                Label("Unknown action \(id)", systemImage: "exclamationmark.triangle.fill")
                    .font(Typo.meta)
                    .foregroundStyle(Tint.red.color)
            }
            if shown.isEmpty, actions.isEmpty == false {
                Text("No actions match “\(session.searchText)”")
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
            }
            if tiles.isEmpty == false {
                LazyVGrid(columns: gridColumns(ConfigActionGridColumns.tiles(width: width)), spacing: Space.s) {
                    ForEach(tiles) { tile in
                        QuickActionTile(model: tile) {
                            perform(tile.id)
                        }
                    }
                }
            }
            if scripts.isEmpty == false {
                LazyVGrid(columns: gridColumns(ConfigActionGridColumns.cards(width: width)), alignment: .leading, spacing: Space.s) {
                    ForEach(scripts) { resolved in
                        card(resolved)
                    }
                }
            }
        }
    }

    private func card(_ resolved: ResolvedAction) -> some View {
        ScriptCard(
            model: ScriptRowMapper.model(for: resolved, isRunning: store.isRunning(resolved.id), lastRun: store.lastRun(of: resolved.id), editor: settings.values.editor, isFavorite: false),
            onRun: { store.request(resolved, item: item, slot: rowSlot(resolved)) },
            onStop: { store.stop(resolved.id) },
            onEdit: { path in appActions.openInEditor(path: path, editor: settings.values.editor) },
            onReveal: { path in appActions.openInFinder(path: path) },
            ordering: nil
        ) {
            if let pending = store.pending(in: rowSlot(resolved)) {
                ConfigActionPrompt(pending: pending)
            }
            ConfigActionResultView(action: resolved)
        }
    }

    private func gridColumns(_ count: Int) -> [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: Space.s, alignment: .top), count: count)
    }

    private func tileModel(_ action: CatalogAction) -> QuickActionTileModel {
        QuickActionTileMapper.model(for: action, scheme: store.effective.scheme, branch: store.currentBranch, words: words, isBuildRunning: build.isRunning, isRunning: false)
    }

    private func perform(_ id: String) {
        guard case let .builtin(builtin) = actions.first(where: { $0.id == id }) else { return }
        appActions.perform(builtin)
    }

    private func rowSlot(_ action: ResolvedAction) -> String {
        "\(slot):\(action.id)"
    }

    private func matches(_ action: CatalogAction) -> Bool {
        switch action {
        case .builtin:
            session.matchesSearch(tileModel(action).title)
        case let .config(resolved):
            session.matchesSearch(resolved.config.title, resolved.config.subtitle ?? "")
        }
    }
}

#Preview {
    CustomTabActionsSection(title: "Project", actions: [], missing: ["old-action"], slot: "preview", item: .none, width: 692)
        .padding()
        .previewEnvironment()
}
