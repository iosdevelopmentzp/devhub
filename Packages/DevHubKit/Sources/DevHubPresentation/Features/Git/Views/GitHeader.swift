import SwiftUI
import DevHubDomain
import DevHubUI

struct GitHeader: View {
    @Environment(GitStore.self) private var git
    @Environment(GitChangesStore.self) private var changes
    @Environment(BranchStatusStore.self) private var branchStatus
    @Environment(CIBranchRunsStore.self) private var ciRuns
    @Environment(OpenPullRequestsStore.self) private var openPullRequests
    @Environment(AppActions.self) private var appActions
    @Environment(SettingsStore.self) private var settings
    @Environment(NewPullRequestStore.self) private var newPullRequest
    @Environment(ConfigActionsStore.self) private var configActions
    @Environment(\.codeHostWords) private var words

    @State private var confirming: Confirmation?
    @State private var stashMessage = ""
    @State private var selectedStep: FlowStep.ID?

    enum Confirmation {
        case forcePush
        case rebase
        case stash
    }

    var body: some View {
        PanelCard {
            VStack(alignment: .leading, spacing: Space.m) {
                topLine
                if let snapshot = git.snapshot {
                    let model = model(for: snapshot)
                    branchLine(model)
                    BranchPathView(status: branchStatus.status(ofCheckout: git.checkoutPath), style: .full) { step in
                        selectedStep = selectedStep == step ? nil : step
                    }
                    .frame(maxWidth: Space.contentMaxWidth, alignment: .leading)
                    if let selectedStep {
                        stepDetail(GitStepDetailMapper.detail(for: selectedStep, snapshot: snapshot, hasCodeHost: model.webBranch != nil, hasCircleCI: ciRuns.isAvailable, words: words))
                    }
                    if model.hasFacts {
                        GitHeaderFactsLine(model: model) {
                            git.section = .stash
                        }
                    }
                    if let operationText = model.operationText {
                        GitOperationBanner(
                            text: operationText,
                            canContinue: model.canContinueOperation,
                            launch: model.conflictsLaunch,
                            onTerminal: { appActions.openTerminal(at: git.checkoutPath) },
                            onContinue: { git.continueRebase() },
                            onAbort: { git.abortOperation() }
                        )
                    }
                    GitHeaderActionRow(
                        model: model,
                        onAction: perform,
                        onConfigAction: runConfigAction,
                        onTerminal: { appActions.openTerminal(at: git.checkoutPath) },
                        onNewPullRequest: { appActions.startPullRequest(branch: $0, origin: .header) },
                        onOpenWeb: { appActions.openBranchOnWeb($0) }
                    )
                    .disabled(git.isBusy)
                    ConfigActionResults(placement: .gitPills, slot: Placement.gitPills.slot)
                    if let confirming {
                        confirmation(confirming, model: model)
                    }
                    if newPullRequest.draft?.origin == .header {
                        NewPullRequestForm()
                    }
                }
            }
        }
        .animation(Motion.fold, value: confirming)
        .animation(Motion.fold, value: selectedStep)
        .onChange(of: git.currentBranch) {
            selectedStep = nil
        }
        .task(id: git.snapshot?.branch) {
            await branchStatus.refreshIfStale(branch: git.currentBranch)
        }
        .task(id: git.snapshot?.branch) {
            guard let branch = git.currentBranch else { return }
            await ciRuns.refreshIfStale(branch: branch)
        }
        .task(id: operationKey) {
            guard git.snapshot?.operation != nil else { return }
            await changes.refresh()
        }
    }

    private var operationKey: String {
        "\(git.snapshot?.operation ?? "")#\(git.snapshot?.head ?? "")"
    }

    private func model(for snapshot: GitSnapshot) -> GitHeaderModel {
        GitHeaderMapper.model(
            for: snapshot,
            baseName: git.baseName,
            ticket: git.gitSettings.ticket(fallbackURL: settings.values.ticketURLTemplate),
            words: words,
            checkoutPath: git.checkoutPath,
            conflictedFiles: snapshot.operation == nil ? [] : changes.conflicted.map(\.path),
            pills: ConfigActionItemMapper.models(for: configActions.actions(for: .gitPills), isRunning: configActions.isRunning)
        )
    }

    private var topLine: some View {
        HStack(spacing: Space.s) {
            Spacer()
            if let busy = git.busyTitle {
                ProgressView()
                    .controlSize(.mini)
                Text(busy + "…")
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
            } else if let fetched = git.snapshot?.lastFetch {
                Text(GitHeaderMapper.fetchedText(fetched))
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
            }
            IconButton(systemImage: "arrow.clockwise", help: "Re-read the repository") {
                Task { await git.refresh() }
            }
            .disabled(git.isLoading)
        }
        .controlSize(.small)
    }

    private func branchLine(_ model: GitHeaderModel) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s) {
            Text(model.branchTitle)
                .font(Typo.title)
                .lineLimit(1)
                .truncationMode(.middle)
                .copyOnClick(model.branchCopyValue, label: model.branchCopyValue)
                .hintWhenTruncated(model.branchTitle)
            Text(model.head)
                .font(Typo.mono)
                .foregroundStyle(.secondary)
                .fixedSize()
                .copyOnClick(model.head, label: model.head)
        }
    }

    private func stepDetail(_ detail: GitStepDetailModel) -> some View {
        GitStepDetailLine(
            model: detail,
            onAction: perform,
            onClose: { selectedStep = nil },
            request: { pullRequestLine },
            checks: { ciLine }
        )
    }

    private var pullRequestLine: some View {
        let read = branchStatus.read(forBranch: git.currentBranch)
        return PullRequestLine(
            model: PullRequestLineMapper.model(
                status: read?.status,
                error: read?.failure,
                isLoading: read?.isLoading ?? false,
                openRequest: git.currentBranch.flatMap(openPullRequests.request(forBranch:)),
                username: openPullRequests.username,
                words: words
            ),
            terminalPath: git.checkoutPath,
            onRefresh: { Task { await branchStatus.refresh(branch: git.currentBranch) } }
        )
    }

    private var ciLine: some View {
        CIBranchLine(
            model: CIBranchLineMapper.model(
                run: ciRuns.run,
                workflows: ciRuns.workflows,
                error: ciRuns.error,
                isLoading: ciRuns.isLoading,
                loadedBranch: ciRuns.loadedBranch,
                branch: git.currentBranch,
                busy: ciRuns.busyWorkflows,
                slug: ciRuns.slug,
                base: CIWorkflowLink.base(of: branchStatus.read(forBranch: git.currentBranch)?.status?.pipeline?.webURL?.absoluteString),
                words: words
            ),
            onRefresh: refreshCI,
            onRerun: { ciRuns.rerun($0, named: $1) },
            onCancel: { ciRuns.cancel($0, named: $1) }
        )
    }

    private func refreshCI() {
        guard let branch = git.currentBranch else { return }
        Task {
            await ciRuns.refresh(branch: branch)
        }
    }

    private func runConfigAction(_ id: String) {
        configActions.request(
            id: id,
            item: ActionItemContext(branch: git.currentBranch, worktreePath: git.checkoutPath),
            slot: Placement.gitPills.slot
        )
    }

    private func perform(_ action: GitStepAction) {
        switch action {
        case .showChanges:
            git.section = .changes
        case .stash:
            perform(GitHeaderAction.stash)
        case .push:
            git.push()
        case .pull:
            git.pull()
        }
    }

    private func perform(_ action: GitHeaderAction) {
        switch action {
        case .fetch:
            git.fetch()
        case .pull:
            git.pull()
        case .push:
            git.push()
        case .forcePush:
            confirming = .forcePush
        case .rebase:
            confirming = .rebase
        case .updateBase:
            git.updateBase()
        case .stash:
            stashMessage = ""
            confirming = .stash
        case .popStash:
            git.popStash()
        }
    }

    @ViewBuilder
    private func confirmation(_ kind: Confirmation, model: GitHeaderModel) -> some View {
        if kind == .stash {
            stashField
        } else {
            InlineConfirmation(
                kind == .forcePush ? model.forcePushMessage : model.rebaseMessage,
                confirmTitle: kind == .forcePush ? "Force Push" : "Rebase",
                confirmRole: nil,
                tint: kind == .forcePush ? Tint.red.color : Tint.orange.color,
                onCancel: { confirming = nil },
                onConfirm: {
                    confirming = nil
                    if kind == .forcePush {
                        git.forcePush()
                    } else {
                        git.rebaseOnBase()
                    }
                }
            )
        }
    }

    private var stashField: some View {
        HStack(spacing: Space.s) {
            Image(systemName: "tray.and.arrow.down")
                .foregroundStyle(.secondary)
            TextField("Message (optional)", text: $stashMessage)
                .textFieldStyle(.roundedBorder)
                .onSubmit(stash)
            Button("Cancel") { confirming = nil }
            Button("Stash", action: stash)
        }
        .controlSize(.small)
    }

    private func stash() {
        confirming = nil
        git.stash(message: stashMessage)
    }
}

#Preview {
    GitHeader()
        .padding()
        .previewEnvironment()
}
