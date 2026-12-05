import SwiftUI
import DevHubDomain
import DevHubUI

struct PullRequestsPage: View {
    @Environment(PullRequestsStore.self) private var pullRequests
    @Environment(PullRequestDetailStore.self) private var detailStore
    @Environment(PullRequestPeopleStore.self) private var people
    @Environment(AITextStore.self) private var aiText
    @Environment(CIAutoRerunStore.self) private var autoRerun
    @Environment(CIDiagnosticsStore.self) private var ciDiagnostics
    @Environment(SettingsStore.self) private var settings
    @Environment(AppActions.self) private var appActions
    @Environment(ConfigActionsStore.self) private var configActions
    @Environment(\.openPullRequestWindow) private var openPullRequestWindow
    @Environment(\.codeHostWords) private var words

    let summary: PullRequestSummary?
    let row: PullRequestRowModel?
    let context: PullRequestRowContext
    let isPage: Bool
    let isPickingLaunch: Bool
    let onBack: () -> Void
    let onRequestLaunch: () -> Void
    let onCancelLaunch: () -> Void

    @State private var isFinding = false
    @FocusState private var isFindFocused: Bool

    var body: some View {
        let details = summary.map(details(for:))
        let actions = summary.map(detailActions(for:)) ?? .preview
        VStack(spacing: 0) {
            if isPage {
                BackBar(words.requestsTitle, action: onBack)
                Divider()
                if isFinding, case .loaded(let loaded)? = details?.content {
                    DiffFindBar(model: loaded.find, focus: $isFindFocused, onChange: actions.setFindQuery, onStep: { actions.stepFind($0, loaded.find.matches) }, onClose: { closeFind(actions) })
                    Divider()
                }
            }
            PullRequestDetailsPane(
                model: row,
                details: details,
                isPickingLaunch: isPickingLaunch,
                detailActions: actions,
                onRequestLaunch: onRequestLaunch,
                onCancelLaunch: onCancelLaunch,
                onAction: { kind in
                    guard let id = summary?.id else { return }
                    pullRequests.perform(kind, on: id)
                },
                onMerge: { kind, squash, remove in
                    guard let id = summary?.id else { return }
                    pullRequests.merge(id, kind: kind, squash: squash, removeSourceBranch: remove)
                }
            )
        }
        .background(Theme.surface)
        .background {
            if isPage {
                Button("Find", action: openFind)
                    .keyboardShortcut("f", modifiers: .command)
                    .frame(width: 0, height: 0)
                    .opacity(0)
                    .accessibilityHidden(true)
            }
        }
        .task(id: summary?.id) {
            guard let id = summary?.id else { return }
            await detailStore.load(id)
            await people.loadIfNeeded()
        }
    }

    private var detailContext: PullRequestRowContext {
        var context = context
        context.people = people.people
        context.teams = people.teams
        context.busyPeopleIDs = people.busyIDs
        context.explanations = aiText.explanations
        context.explainingIDs = aiText.explainingIDs
        context.aiProvider = aiText.defaultProvider
        return context
    }

    private func details(for summary: PullRequestSummary) -> PullRequestDetailsModel {
        let id = summary.id
        return PullRequestDetailsMapper.model(
            summary: summary,
            details: detailStore.details[id],
            diffs: detailStore.diffs[id],
            error: detailStore.errors[id],
            review: detailStore.review(of: id),
            context: detailContext
        )
    }

    private func detailActions(for summary: PullRequestSummary) -> PullRequestDetailActions {
        PullRequestDetailActions.live(for: summary, detailStore: detailStore, people: people, aiText: aiText, autoRerun: autoRerun, diagnostics: ciDiagnostics, pullRequests: pullRequests, settings: settings, appActions: appActions, configActions: configActions, openWindow: openPullRequestWindow)
    }

    private func openFind() {
        isFinding = true
        Task { isFindFocused = true }
    }

    private func closeFind(_ actions: PullRequestDetailActions) {
        actions.endFind()
        isFinding = false
    }
}

#Preview {
    PullRequestsPage(
        summary: nil,
        row: .preview,
        context: PullRequestRowContext(username: "alex", scope: .all, seenAt: nil, now: .now, isMainCheckoutClean: true, ticket: .standard, words: .gitLab, staleDays: 14, hiddenFiles: [], watchedIDs: []),
        isPage: true,
        isPickingLaunch: false,
        onBack: {},
        onRequestLaunch: {},
        onCancelLaunch: {}
    )
    .previewEnvironment()
}
