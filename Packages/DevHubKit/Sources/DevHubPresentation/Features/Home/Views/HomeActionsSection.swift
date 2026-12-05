import SwiftUI
import DevHubDomain
import DevHubUI

struct HomeActionsSection: View {
    @Environment(ProjectSession.self) private var session
    @Environment(ConfigStore.self) private var config
    @Environment(ConfigActionsStore.self) private var store
    @Environment(ScriptListStore.self) private var scriptList
    @Environment(BuildStore.self) private var build
    @Environment(AppActions.self) private var appActions
    @Environment(Toaster.self) private var toaster
    @Environment(\.codeHostWords) private var words

    let width: CGFloat

    @State private var showsHint = false

    var body: some View {
        let tiles = tileModels
        let scripts = arrangedScripts
        let shownScripts = scripts.filter { session.matchesSearch($0.config.title, $0.config.subtitle ?? "", $0.origin.fileName) }
        VStack(alignment: .leading, spacing: Space.s) {
            SectionHeader("Actions & scripts") {
                HStack(spacing: Space.xs) {
                    IconButton(systemImage: "lightbulb", help: "How to add your own script") {
                        showsHint.toggle()
                    }
                    IconButton(systemImage: "arrow.up.forward.square", help: folderHint) {
                        revealFolder()
                    }
                    TabSearchField()
                }
            }
            if showsHint || scripts.isEmpty {
                ScriptHintCard()
            }
            if tiles.isEmpty, shownScripts.isEmpty, session.searchText.isEmpty == false {
                Text("No actions or scripts match “\(session.searchText)”")
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
            }
            QuickActionsSection(tiles: tiles, columns: ConfigActionGridColumns.tiles(width: width))
            if shownScripts.isEmpty == false {
                ScriptsSection(scripts: shownScripts, ids: scripts.map(\.id), columns: ConfigActionGridColumns.cards(width: width))
            }
        }
    }

    private var tileModels: [QuickActionTileModel] {
        let branch = store.currentBranch
        let scheme = store.effective.scheme
        return store.actions(for: .homeQuickActions)
            .map { QuickActionTileMapper.model(for: $0, scheme: scheme, branch: branch, words: words, isBuildRunning: build.isRunning, isRunning: store.isRunning($0.id)) }
            .filter { session.matchesSearch($0.title, $0.subtitle) }
    }

    private var arrangedScripts: [ResolvedAction] {
        let all = store.actions(for: .homeScripts).compactMap(\.resolved)
        let byID = Dictionary(all.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        return scriptList.arranged(all.map(\.id)).compactMap { byID[$0] }
    }

    private var folderHint: String {
        guard let folder = scriptsFolder else { return "Open the .devhub folder" }
        return "Open the .devhub folder. Scripts live in \(folder.abbreviatingHome)"
    }

    private var scriptsFolder: String? {
        let preferred: [ConfigLayer] = [.project, .user, .global]
        return preferred.lazy
            .compactMap { layer in config.resolved.layers.first { $0.layer == layer && $0.exists } }
            .first
            .map { $0.directory + "/scripts" }
    }

    private func revealFolder() {
        Task {
            guard let folder = await config.existingFolder() else {
                toaster.show("No .devhub folder yet. Create the example in Settings.")
                return
            }
            appActions.openInFinder(path: folder)
        }
    }
}

#Preview {
    ScrollView {
        HomeActionsSection(width: 692)
            .padding(Space.gutter)
    }
    .previewEnvironment()
}
