import SwiftUI
import DevHubDomain
import DevHubUI

struct CommandPalette: View {
    @Environment(Navigator.self) private var navigator
    @Environment(AppActions.self) private var appActions
    @Environment(ConfigStore.self) private var config
    @Environment(ConfigActionsStore.self) private var configActions
    @Environment(SimulatorsStore.self) private var simulators
    @Environment(BuildStore.self) private var build
    @Environment(WorkContext.self) private var context
    @Environment(WorktreesStore.self) private var worktrees
    @Environment(PullRequestsStore.self) private var pullRequests
    @Environment(AISessionsStore.self) private var sessions
    @Environment(KeepAwakeStore.self) private var keepAwake
    @Environment(ProjectSession.self) private var session
    @Environment(CommandLineStore.self) private var commandLine
    @Environment(\.codeHostWords) private var words

    @Binding var recents: PaletteRecents
    let onClose: () -> Void

    @State private var highlighted = 0
    @FocusState private var isFocused: Bool

    private static let slot = "palette"
    private static let width: CGFloat = 560
    private static let height: CGFloat = 460
    private static let prompt = "Search or run: a tab, an action, a branch, a simulator… or > and a command"

    var body: some View {
        let query = navigator.paletteQuery
        let groups = PaletteMapper.commandLineGroup(query: query, folder: commandLine.location.folder).map { [$0] }
            ?? PaletteMapper.groups(for: items, query: query, recents: recents)
        let matches = groups.flatMap(\.items)
        VStack(alignment: .leading, spacing: 0) {
            field(matches)
            Divider()
            if let pending = configActions.pending(in: Self.slot) {
                ConfigActionPrompt(pending: pending)
                    .padding(Space.m)
                Divider()
            }
            if matches.isEmpty {
                Text("Nothing matches “\(query)”")
                    .font(Typo.body)
                    .foregroundStyle(.secondary)
                    .padding(Space.m)
                Spacer(minLength: 0)
            } else {
                list(groups, matches: matches, words: PaletteHighlight.words(in: query))
            }
            Divider()
            PaletteKeyRow()
        }
        .frame(width: Self.width, height: Self.height, alignment: .top)
        .onAppear { isFocused = true }
    }

    private func field(_ matches: [PaletteItem]) -> some View {
        @Bindable var navigator = navigator
        return HStack(spacing: Space.s) {
            Image(systemName: "magnifyingglass")
                .font(Typo.title.weight(.regular))
                .foregroundStyle(.secondary)
            TextField(Self.prompt, text: $navigator.paletteQuery)
                .textFieldStyle(.plain)
                .font(Typo.title.weight(.regular))
                .focused($isFocused)
                .onSubmit { run(matches) }
                .onKeyPress(.downArrow) {
                    highlighted = min(highlighted + 1, max(matches.count - 1, 0))
                    return .handled
                }
                .onKeyPress(.upArrow) {
                    highlighted = max(highlighted - 1, 0)
                    return .handled
                }
                .onKeyPress(.escape) {
                    onClose()
                    return .handled
                }
                .onChange(of: navigator.paletteQuery) { highlighted = 0 }
        }
        .padding(Space.m)
    }

    private func list(_ groups: [PaletteGroup], matches: [PaletteItem], words: [String]) -> some View {
        let highlightedID = matches.indices.contains(highlighted) ? matches[highlighted].id : nil
        return ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(groups) { group in
                        ListSectionHeader(group.title, topPadding: Space.s, bottomPadding: Space.xs)
                        ForEach(group.items) { item in
                            PaletteRow(item: item, words: words, isHighlighted: item.id == highlightedID) {
                                perform(item)
                            }
                            .id(item.id)
                        }
                    }
                }
                .padding(.bottom, Space.xs)
            }
            .onChange(of: highlighted) {
                guard matches.indices.contains(highlighted) else { return }
                proxy.scrollTo(matches[highlighted].id)
            }
        }
    }

    private var items: [PaletteItem] {
        PaletteMapper.items(
            from: PaletteSources(
                tabs: TabItemMapper.allItems(layout: navigator.layout, customTabs: config.resolved.tabs, words: words),
                actions: paletteActions,
                simulators: simulators.all,
                targetID: build.target?.id,
                branches: worktrees.localBranches,
                currentBranch: context.currentBranch,
                activePath: context.checkoutPath,
                contextTarget: WorkContextLabelMapper.label(of: context, worktrees: worktrees).target,
                worktrees: worktrees.worktrees,
                pullRequests: pullRequests.requests,
                sessions: sessions.scoped,
                favoriteSessionIDs: sessions.favoriteIDs,
                isKeepAwakeOn: keepAwake.isActive,
                keepsDisplayOn: keepAwake.keepsDisplayOn,
                projects: session.projects,
                selectedProjectID: session.selectedProjectID,
                requestNumber: words.reference
            ),
            actionTitle: { QuickActionTileMapper.model(for: $0, scheme: configActions.effective.scheme, branch: context.currentBranch, words: words, isBuildRunning: build.isRunning, isRunning: false).title }
        )
    }

    private var paletteActions: [CatalogAction] {
        BuiltinAction.allCases.map(CatalogAction.builtin) + config.resolved.actions.filter { $0.origin.isExecutable }.map(CatalogAction.config).filter(configActions.isVisible)
    }

    private func run(_ matches: [PaletteItem]) {
        guard matches.indices.contains(highlighted) else { return }
        perform(matches[highlighted])
    }

    private func perform(_ item: PaletteItem) {
        recents = recents.adding(item.id)
        switch item.command {
        case .showTab(let id):
            navigator.show(id)
        case .runAction(let action):
            switch action {
            case .builtin(let builtin):
                appActions.perform(builtin)
            case .config(let resolved):
                configActions.request(resolved, item: .none, slot: Self.slot)
                guard action.needsPrompt == false else { return }
            }
        case .selectTarget(let id):
            appActions.selectBuildTarget(id)
        case .buildAndRun(let id):
            appActions.buildAndRun(on: id)
        case .switchBranch(let branch):
            appActions.switchToBranch(branch)
        case .buildBranch(let branch):
            appActions.buildAndRun(branch: branch)
        case .createWorktree(let branch):
            appActions.createWorktree(branch: branch)
        case .makeActive(let path):
            appActions.makeActive(path: path)
        case .buildWorktree(let id):
            appActions.buildAndRun(worktreeID: id)
        case .openFolder(let path):
            appActions.openInFinder(path: path)
        case .showPullRequest(let iid):
            appActions.showPullRequest(iid: iid)
        case let .resumeSession(command, folder, title):
            appActions.runInTerminal(command, at: folder, title: title)
        case let .startSession(provider, folder):
            appActions.startAISession(provider, at: folder)
        case .openSettings:
            appActions.openSettings()
        case .toggleKeepAwake:
            keepAwake.toggle()
        case .toggleKeepDisplayOn:
            keepAwake.toggleDisplay()
        case .selectProject(let id):
            session.selectedProjectID = id
        case .runInCommandLine(let command):
            appActions.runInCommandLine(command)
        }
        onClose()
    }
}

#Preview {
    @Previewable @State var recents = PaletteRecents().adding("tab:git")
    CommandPalette(recents: $recents, onClose: {})
        .previewEnvironment()
}
