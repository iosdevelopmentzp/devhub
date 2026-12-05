import SwiftUI
import DevHubDomain
import DevHubUI

struct PullRequestWindowView: View {
    @Environment(PullRequestsStore.self) private var pullRequests
    @Environment(OpenPullRequestsStore.self) private var openPullRequests
    @Environment(PullRequestSubscriptionsStore.self) private var subscriptions
    @Environment(CIWatchStore.self) private var ciWatch
    @Environment(PullRequestDetailStore.self) private var detailStore
    @Environment(PullRequestPeopleStore.self) private var people
    @Environment(AITextStore.self) private var aiText
    @Environment(CIAutoRerunStore.self) private var autoRerun
    @Environment(CIDiagnosticsStore.self) private var ciDiagnostics
    @Environment(AppActions.self) private var appActions
    @Environment(GitStore.self) private var git
    @Environment(WorkContext.self) private var workContext
    @Environment(WorktreesStore.self) private var worktrees
    @Environment(SettingsStore.self) private var settings
    @Environment(ConfigActionsStore.self) private var configActions
    @Environment(\.codeHostWords) private var words

    let summary: PullRequestSummary

    @State private var isPickingLaunch = false
    @State private var selectedFileID: String?
    @FocusState private var isFindFocused: Bool

    static let sidebarWidth: CGFloat = 280
    private static let trayMaxHeight: CGFloat = 320

    var body: some View {
        let details = details
        let detailActions = detailActions
        ScrollViewReader { proxy in
            HStack(spacing: 0) {
                PullRequestFileSidebar(model: sidebar(details), selectedID: selectedFileID, actions: detailActions) { id in
                    selectedFileID = id
                    detailStore.revealFile(id, of: summary.id)
                }
                .frame(width: Self.sidebarWidth)
                .frame(minHeight: 0, maxHeight: .infinity)
                Divider()
                VStack(spacing: 0) {
                    PullRequestDetailsHeader(
                        row: row,
                        isPickingLaunch: isPickingLaunch,
                        detailActions: detailActions,
                        onRequestLaunch: { isPickingLaunch = true },
                        onCancelLaunch: { isPickingLaunch = false },
                        onAction: { pullRequests.perform($0, on: summary.id) },
                        onMerge: { pullRequests.merge(summary.id, kind: $0, squash: $1, removeSourceBranch: $2) }
                    )
                    PullRequestDetailsAnchorBar(chips: loaded(details)?.anchors ?? [], onSelect: { anchor in
                        withAnimation(Motion.standard) {
                            proxy.scrollTo(anchor.scrollID, anchor: .top)
                        }
                    }) {
                        if loaded(details)?.isRefreshing == true {
                            ProgressView()
                                .controlSize(.small)
                        }
                        IconButton(systemImage: "arrow.clockwise", help: "Read the \(words.request) again from \(words.name): description, threads, \(words.checks) and files. Viewed marks, open files and layouts stay. ⌘R", action: detailActions.refresh)
                            .disabled(loaded(details)?.isRefreshing == true)
                    }
                    Divider()
                    if let loaded = loaded(details) {
                        DiffFindBar(model: loaded.find, focus: $isFindFocused, onChange: detailActions.setFindQuery, onStep: { detailActions.stepFind($0, loaded.find.matches) }, onClose: nil)
                        Divider()
                    }
                    requestScroll(details: details, actions: detailActions)
                    OperationsStrip(origin: .pullRequest(summary.id))
                }
            }
            .environment(\.diffScrollProxy, proxy)
            .onChange(of: detailStore.focus(of: summary.id)) { _, focus in
                guard let focus else { return }
                selectedFileID = focus.path
            }
        }
        .frame(minWidth: 1_000, maxWidth: .infinity, minHeight: 560, maxHeight: .infinity)
        .background(Theme.surface)
        .background {
            VStack {
                Button("Refresh", action: detailActions.refresh)
                    .keyboardShortcut("r")
                Button("Find") { isFindFocused = true }
                    .keyboardShortcut("f")
            }
            .frame(width: 0, height: 0)
            .opacity(0)
            .accessibilityHidden(true)
        }
        .task {
            await detailStore.load(summary.id)
            await people.loadIfNeeded()
        }
    }

    private func requestScroll(details: PullRequestDetailsModel, actions detailActions: PullRequestDetailActions) -> some View {
        ScrollView {
            PullRequestDetailsView(model: details, actions: detailActions)
                .coordinateSpace(.named(DiffViewport.coordinateSpace))
        }
        .modifier(DiffViewportModifier {
            if let loaded = loaded(details) {
                PinnedFileHeader(files: loaded.files, actions: detailActions)
            }
        })
        .background(Theme.base)
        .overlay(alignment: .bottom) {
            OperationsTray(origin: .pullRequest(summary.id), maxHeight: Self.trayMaxHeight)
        }
    }

    private var row: PullRequestRowModel {
        PullRequestRowMapper.model(
            for: current,
            context: context,
            local: PullRequestLocalStateMapper.state(for: current.sourceBranch, context: workContext, worktrees: worktrees),
            isBusy: pullRequests.isBusy(summary.id),
            isExpanded: true,
            configActions: []
        )
    }

    private func loaded(_ details: PullRequestDetailsModel) -> PullRequestDetailsModel.Loaded? {
        guard case .loaded(let loaded) = details.content else { return nil }
        return loaded
    }

    private var detailActions: PullRequestDetailActions {
        PullRequestDetailActions.live(for: current, detailStore: detailStore, people: people, aiText: aiText, autoRerun: autoRerun, diagnostics: ciDiagnostics, pullRequests: pullRequests, settings: settings, appActions: appActions, configActions: configActions, openWindow: nil)
    }

    private var current: PullRequestSummary {
        if let listed = pullRequests.requests.first(where: { $0.id == summary.id }) {
            return listed
        }
        if let open = openPullRequests.requestsByBranch[summary.sourceBranch], open.id == summary.id {
            return open
        }
        return summary
    }

    private func sidebar(_ details: PullRequestDetailsModel) -> PullRequestFileSidebarModel? {
        guard case .loaded(let loaded) = details.content else { return nil }
        return PullRequestFileSidebarMapper.model(for: loaded)
    }

    private var context: PullRequestRowContext {
        PullRequestRowContext(
            username: pullRequests.username,
            reviewTeams: openPullRequests.reviewTeams,
            reviewQueue: openPullRequests.reviewQueue,
            scope: .all,
            seenAt: nil,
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
            people: people.people,
            teams: people.teams,
            busyPeopleIDs: people.busyIDs,
            explanations: aiText.explanations,
            explainingIDs: aiText.explainingIDs,
            aiProvider: aiText.defaultProvider
        )
    }

    private var details: PullRequestDetailsModel {
        RenderBench.measureMapper {
            PullRequestDetailsMapper.model(
                summary: current,
                details: detailStore.details[summary.id],
                diffs: detailStore.diffs[summary.id],
                error: detailStore.errors[summary.id],
                review: detailStore.review(of: summary.id),
                context: context
            )
        }
    }
}

#Preview {
    PullRequestWindowView(
        summary: PullRequestSummary(
            iid: 1842,
            title: "ABC-2324: Paid call payment",
            state: .opened,
            isDraft: false,
            webURL: URL(string: "https://gitlab.com/example/app/-/merge_requests/1842"),
            author: "alex",
            sourceBranch: "feature/ABC-2324-paid-call",
            targetBranch: "dev",
            hasConflicts: false,
            detailedStatus: .notApproved,
            commentCount: 4,
            updatedAt: nil,
            pipeline: PipelineInfo(status: .running, webURL: nil, updatedAt: nil),
            approvedBy: [],
            labels: ["feature"]
        )
    )
    .previewEnvironment()
    .frame(width: 1_120, height: 760)
}
