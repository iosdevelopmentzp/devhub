import SwiftUI
import DevHubDomain
import DevHubUI

struct PullRequestsView: View {
    @Environment(ProjectSession.self) private var session
    @Environment(PullRequestsStore.self) private var pullRequests
    @Environment(OpenPullRequestsStore.self) private var openPullRequests
    @Environment(PullRequestSubscriptionsStore.self) private var subscriptions
    @Environment(CIWatchStore.self) private var ciWatch
    @Environment(PullRequestDetailStore.self) private var detailStore
    @Environment(PullRequestPeopleStore.self) private var people
    @Environment(AITextStore.self) private var aiText
    @Environment(CIAutoRerunStore.self) private var autoRerun
    @Environment(CIDiagnosticsStore.self) private var ciDiagnostics
    @Environment(Toaster.self) private var toaster
    @Environment(\.panelOpenCount) private var openCount
    @Environment(\.openPullRequestWindow) private var openPullRequestWindow
    @Environment(AppActions.self) private var appActions
    @Environment(GitStore.self) private var git
    @Environment(WorkContext.self) private var workContext
    @Environment(WorktreesStore.self) private var worktrees
    @Environment(SettingsStore.self) private var settings
    @Environment(NewPullRequestStore.self) private var newPullRequest
    @Environment(ConfigActionsStore.self) private var configActions
    @Environment(AILaunchStore.self) private var aiLaunch
    @Environment(\.codeHostWords) private var words

    @State private var launchID: PullRequestSummary.ID?
    @State private var dragFraction: CGFloat?
    @State private var dragStartWidth: CGFloat?

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let mode = PullRequestsLayout.mode(forWidth: width, listFraction: dragFraction ?? CGFloat(pullRequests.listFraction), expandedID: pullRequests.expandedID.flatMap(pullRequests.request(id:))?.id)
            let context = context
            ZStack {
                listScreen(mode: mode, width: width, context: context)
                    .frame(width: width, height: geometry.size.height)
                    .disabled(mode.pageID != nil)
                    .accessibilityHidden(mode.pageID != nil)
                if let id = mode.pageID, let summary = pullRequests.request(id: id) {
                    page(summary, context: context, isPage: true)
                        .frame(width: width, height: geometry.size.height)
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                        .zIndex(1)
                }
            }
        }
        .background(Theme.surface)
        .task(id: "\(openCount)#\(pullRequests.query.scope.rawValue)#\(pullRequests.query.state.rawValue)#\(pullRequests.query.pageSize)") {
            await pullRequests.refreshIfStale()
        }
        .task(id: "\(openCount)#\(pullRequests.scope.rawValue)") {
            pullRequests.beginVisit(now: .now)
        }
        .task(id: openCount) {
            guard git.state == nil else { return }
            await git.refresh()
        }
    }

    private func listScreen(mode: PullRequestsPageMode, width: CGFloat, context: PullRequestRowContext) -> some View {
        let rows = rows(context: context)
        return VStack(spacing: 0) {
            PullRequestsToolbar(count: rows.count, fit: .fit(forWidth: width))
            Divider()
                .overlay(alignment: .bottom) {
                    if pullRequests.isLoading, pullRequests.requests.isEmpty == false {
                        ProgressView()
                            .progressViewStyle(.linear)
                            .controlSize(.mini)
                    }
                }
            if pullRequests.filter.isActive {
                PullRequestsFilterBar(
                    chips: PullRequestFilterChipMapper.chips(for: pullRequests.filter),
                    onRemove: { pullRequests.removeFilter($0) },
                    onClear: { pullRequests.clearFilter() }
                )
                Divider()
            }
            if newPullRequest.draft?.origin == .pullRequests {
                NewPullRequestForm()
                    .padding(Space.gutter)
                Divider()
            }
            if let error = pullRequests.error, pullRequests.requests.isEmpty == false {
                NoticeBar("Cannot read \(words.requests): \(error.localizedDescription)", actionTitle: "Retry") {
                    Task { await pullRequests.refresh() }
                }
                Divider()
            }
            content(mode: mode, width: width, rows: rows, context: context)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func rows(context: PullRequestRowContext) -> [PullRequestRowModel] {
        let actions = rowActions
        return pullRequests.visible
            .filter { session.matchesSearch($0.title, words.reference($0.iid), $0.author, $0.sourceBranch, $0.targetBranch, $0.labels.joined(separator: " ")) }
            .map { rowModel($0, context: context, actions: actions) }
    }

    private func rowModel(_ summary: PullRequestSummary, context: PullRequestRowContext, actions: [ConfigActionItemModel]) -> PullRequestRowModel {
        styled(PullRequestRowMapper.model(for: summary, context: context, local: localState(summary.sourceBranch), isBusy: pullRequests.isBusy(summary.id), isExpanded: summary.id == pullRequests.expandedID, configActions: actions))
    }

    private var rowActions: [ConfigActionItemModel] {
        ConfigActionItemMapper.models(for: configActions.actions(for: .pullRequestsRow), isRunning: configActions.isRunning)
    }

    private func styled(_ model: PullRequestRowModel) -> PullRequestRowModel {
        pullRequests.listStyle == .detailed ? model : PullRequestCalmStyleMapper.calm(model)
    }

    private var context: PullRequestRowContext {
        let threadsSettings = aiLaunch.settings(for: .reviewThreads)
        return PullRequestRowContext(
            username: pullRequests.username,
            reviewTeams: openPullRequests.reviewTeams,
            reviewQueue: openPullRequests.reviewQueue,
            scope: pullRequests.scope,
            seenAt: pullRequests.seenAt,
            now: .now,
            isMainCheckoutClean: workContext.isClean == true,
            ticket: git.gitSettings.ticket(fallbackURL: settings.values.ticketURLTemplate),
            words: words,
            staleDays: git.gitSettings.pullRequests.staleDays,
            hiddenFiles: git.gitSettings.pullRequests.hiddenFiles,
            fileGroups: git.gitSettings.pullRequests.fileGroups,
            diffLayout: pullRequests.diffLayout,
            syntaxColors: settings.values.diffSyntaxColors,
            watchedIDs: openPullRequests.watchedIDs,
            subscriptionChanges: subscriptions.changes,
            onHoldJobs: ciWatch.onHoldJobNames,
            details: detailStore.details,
            reviewThreadsTool: threadsSettings.isEnabled ? threadsSettings.tool : nil
        )
    }

    private func localState(_ branch: String) -> PullRequestLocalState {
        PullRequestLocalStateMapper.state(for: branch, context: workContext, worktrees: worktrees)
    }

    @ViewBuilder
    private func content(mode: PullRequestsPageMode, width: CGFloat, rows: [PullRequestRowModel], context: PullRequestRowContext) -> some View {
        if case .split(let listWidth) = mode {
            HStack(spacing: 0) {
                list(rows, isSplit: true, context: context)
                    .frame(width: listWidth)
                SplitHandle(
                    axis: .vertical,
                    onDrag: { translation in
                        let start = dragStartWidth ?? listWidth
                        dragStartWidth = start
                        dragFraction = PullRequestsLayout.fraction(forListWidth: start + translation, in: width)
                    },
                    onEnd: {
                        if let dragFraction {
                            pullRequests.listFraction = Double(dragFraction)
                        }
                        dragFraction = nil
                        dragStartWidth = nil
                    }
                )
                .hint("Drag to change the width of the list")
                splitPane(context: context)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        } else {
            list(rows, isSplit: false, context: context)
        }
    }

    private func list(_ rows: [PullRequestRowModel], isSplit: Bool, context: PullRequestRowContext) -> some View {
        ListState(
            failure: pullRequests.requests.isEmpty ? pullRequests.error.map(failure) : nil,
            isLoading: pullRequests.hasLoaded == false,
            loadingTitle: "Reading \(words.requests)…",
            empty: pullRequests.visible.isEmpty ? emptyMessage : nil,
            noResultsFor: rows.isEmpty ? session.searchText : nil
        ) {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        ForEach(rows) { model in
                            row(model, isSplit: isSplit, context: context)
                            if let pending = configActions.pending(in: Placement.pullRequestsRow.slot(for: String(model.id))) {
                                ConfigActionPrompt(pending: pending)
                                    .padding(.horizontal, Space.gutter)
                                    .padding(.bottom, Space.s)
                            }
                            Divider()
                                .padding(.leading, Space.gutter + (pullRequests.listStyle == .compact ? PullRequestCompactRow.textInset : PullRequestRow.textInset))
                        }
                        if pullRequests.hasMore {
                            loadMore
                        }
                    }
                    .padding(.bottom, Space.s)
                }
                .onChange(of: pullRequests.revealedID) { _, id in
                    guard let id else { return }
                    proxy.scrollTo(id, anchor: .top)
                }
            }
        }
    }

    private func splitPane(context: PullRequestRowContext) -> some View {
        let summary = pullRequests.expandedID.flatMap(pullRequests.request(id:))
        return page(summary, context: context, isPage: false)
    }

    private func page(_ summary: PullRequestSummary?, context: PullRequestRowContext, isPage: Bool) -> some View {
        PullRequestsPage(
            summary: summary,
            row: summary.map { rowModel($0, context: context, actions: rowActions) },
            context: context,
            isPage: isPage,
            isPickingLaunch: summary.map { launchID == $0.id } ?? false,
            onBack: { close(summary?.id) },
            onRequestLaunch: { launchID = summary?.id },
            onCancelLaunch: { launchID = nil }
        )
        .id(summary?.id)
    }

    private var loadMore: some View {
        HStack(spacing: Space.s) {
            Spacer()
            if pullRequests.isLoadingMore {
                ProgressView()
                    .controlSize(.small)
            }
            Button("Load \(pullRequests.query.pageSize) more", systemImage: "arrow.down.circle") {
                Task { await pullRequests.loadMore() }
            }
            .controlSize(.small)
            .disabled(pullRequests.isLoadingMore)
            .hint("DevHub reads \(pullRequests.query.pageSize) \(words.requests) at a time. Set the number with git.pullRequests.pageSize in project.json. Search and filters work on the loaded ones.")
            Spacer()
        }
        .padding(.vertical, Space.s + 2)
    }

    @ViewBuilder
    private func row(_ model: PullRequestRowModel, isSplit: Bool, context: PullRequestRowContext) -> some View {
        if pullRequests.listStyle == .compact, let summary = pullRequests.request(id: model.id) {
            PullRequestCompactRow(
                model: PullRequestCompactRowMapper.model(for: summary, row: model, context: context),
                isSelected: model.isExpanded && isSplit,
                onToggle: { toggle(model.id, isSplit: isSplit) }
            )
        } else {
            fullRow(model, isSplit: isSplit)
        }
    }

    private func fullRow(_ model: PullRequestRowModel, isSplit: Bool) -> some View {
        let summary = pullRequests.request(id: model.id)
        return PullRequestRow(
            model: model,
            isSelected: model.isExpanded && isSplit,
            isNarrow: isSplit,
            isPickingLaunch: launchID == model.id && model.isExpanded == false,
            detailActions: summary.map(detailActions(for:)) ?? .preview,
            onToggle: { toggle(model.id, isSplit: isSplit) },
            onRequestLaunch: { launchID = model.id },
            onCancelLaunch: { launchID = nil },
            onAction: { pullRequests.perform($0, on: model.id) },
            onMerge: { pullRequests.merge(model.id, kind: $0, squash: $1, removeSourceBranch: $2) },
            onLabel: { pullRequests.toggleLabel($0) }
        )
    }

    private func toggle(_ id: PullRequestSummary.ID, isSplit: Bool) {
        guard isSplit == false else {
            pullRequests.toggleExpanded(id)
            return
        }
        withAnimation(Motion.standard) {
            pullRequests.toggleExpanded(id)
        }
    }

    private func close(_ id: PullRequestSummary.ID?) {
        guard let id, pullRequests.expandedID == id else { return }
        withAnimation(Motion.standard) {
            pullRequests.toggleExpanded(id)
        }
    }

    private func detailActions(for summary: PullRequestSummary) -> PullRequestDetailActions {
        PullRequestDetailActions.live(for: summary, detailStore: detailStore, people: people, aiText: aiText, autoRerun: autoRerun, diagnostics: ciDiagnostics, pullRequests: pullRequests, settings: settings, appActions: appActions, configActions: configActions, openWindow: openPullRequestWindow)
    }

    private func failure(_ error: PullRequestError) -> ListMessage {
        if case .notLoggedIn(let tool, let host) = error {
            let command = "\(tool) auth login --hostname \(host)"
            return ListMessage.failure(
                "\(tool) is not logged in",
                description: "Run \(command) in Terminal, then retry.",
                actionTitle: "Copy Command"
            ) {
                toaster.copy(command, label: "Login command")
            }
        }
        return ListMessage.failure("Cannot read \(words.requests)", description: error.localizedDescription) {
            Task { await pullRequests.refresh() }
        }
    }

    private var emptyMessage: ListMessage {
        ListMessage(
            "No \(words.requests)",
            systemImage: "arrow.triangle.pull",
            description: pullRequests.filter.isActive
                ? "Nothing matches the filters. Clear them in the filter menu."
                : "Nothing matches \(pullRequests.scope.title) · \(pullRequests.query.state.title)."
        )
    }
}

#Preview {
    PullRequestsView()
        .previewEnvironment()
}
