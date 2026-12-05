import SwiftUI
import DevHubDomain
import DevHubUI

struct GitView: View {
    @Environment(ProjectSession.self) private var session
    @Environment(GitStore.self) private var git
    @Environment(BranchMarksStore.self) private var marks
    @Environment(GitBranchOwnershipStore.self) private var ownership
    @Environment(CommitHistoryStore.self) private var history
    @Environment(BuildStore.self) private var build
    @Environment(OpenPullRequestsStore.self) private var openPullRequests
    @Environment(SettingsStore.self) private var settings
    @Environment(NewPullRequestStore.self) private var newPullRequest
    @Environment(AppActions.self) private var appActions
    @Environment(ConfigActionsStore.self) private var configActions
    @Environment(GitHiddenFilesStore.self) private var hidden
    @Environment(\.panelOpenCount) private var openCount
    @Environment(\.codeHostWords) private var words

    @State private var confirmingDeleteName: String?
    @State private var confirmingSwitchName: String?
    @State private var pullRequestBranchName: String?
    @State private var launchBranchName: String?
    @State private var editingMarkName: String?

    private static let dividerInset: CGFloat = 40

    var body: some View {
        VStack(spacing: 0) {
            GitHeader()
                .padding(Space.gutter)
                .background(Theme.base)
            GitSectionBar()
            Divider()
            content
        }
        .background(Theme.surface)
        .animation(Motion.fold, value: confirmingDeleteName)
        .animation(Motion.fold, value: pullRequestBranchName)
        .animation(Motion.fold, value: editingMarkName)
        .onChange(of: git.stashes.isEmpty) { _, isEmpty in
            guard isEmpty, git.section == .stash else { return }
            git.section = .local
        }
        .task(id: openCount) {
            await git.refresh()
            git.fetchIfStale(everyMinutes: settings.values.autoFetchMinutes, now: .now)
        }
        .task(id: openCount) {
            await openPullRequests.refreshIfStale()
        }
        .task(id: "\(git.checkoutPath)#\(openCount)") {
            await hidden.refresh()
        }
        .task(id: mineCheck) {
            guard let mineCheck else { return }
            await ownership.check(mineCheck.tips)
        }
    }

    private var isShowingMine: Bool {
        ownership.scope == .mine && GitSectionBarMapper.hasBranchScope(git.section)
    }

    private var mineCheck: GitMineCheck? {
        guard isShowingMine, let state = git.state else { return nil }
        return GitMineCheck(
            tips: GitMineBranchesMapper.tips(locals: state.localBranches, remotes: git.section == .remote ? state.remoteBranches : []),
            base: ownership.baseRef,
            emails: ownership.emails
        )
    }

    private var filteredLocals: [GitBranch] {
        (git.state?.localBranches ?? []).filter { branch in
            let mark = marks.mark(for: branch.name)
            return session.matchesSearch(branch.name, branch.subject, mark.note, mark.labels.joined(separator: " "))
        }
    }

    private var localSections: [LocalBranchSectionModel] {
        LocalBranchSectionsMapper.sections(for: filteredLocals, currentBranch: git.currentBranch, pinnedNames: marks.pinnedNames, rowModel: localModel)
    }

    private var mineLocals: [LocalBranchRowModel] {
        GitMineBranchesMapper.locals(filteredLocals, sort: ownership.sort, ownership: ownership.ownership(of:)).map { entry in
            var model = localModel(entry.branch)
            model.isCheckingOwner = entry.isChecking
            return model
        }
    }

    private func localModel(_ branch: GitBranch) -> LocalBranchRowModel {
            LocalBranchRowMapper.model(
                for: branch,
                currentBranch: git.currentBranch,
                worktree: git.worktree(atPath: branch.worktreePath),
                mark: marks.mark(for: branch.name),
                openPullRequest: openPullRequests.request(forBranch: branch.name),
                baseName: git.baseName,
                changedFiles: git.snapshot?.changedFiles ?? 0,
                ticket: git.gitSettings.ticket(fallbackURL: settings.values.ticketURLTemplate),
                words: words,
                isBuildRunning: build.isRunning,
                isBusy: git.isBusy,
                configActions: branchActions
            )
    }

    private var branchActions: [ConfigActionItemModel] {
        ConfigActionItemMapper.models(for: configActions.actions(for: .gitBranchRow), isRunning: configActions.isRunning)
    }

    private var stashRows: [StashRowModel] {
        git.stashes
            .filter { session.matchesSearch($0.message, $0.branch ?? "") }
            .map { StashRowMapper.model(for: $0, isBusy: git.isBusy, expansion: stashExpansion($0)) }
    }

    private var cleanupCandidates: [GitBranch] {
        BranchCleanupPolicy.candidates(branches: filteredLocals, currentBranch: git.currentBranch, baseName: git.baseName, protected: git.gitSettings.protectedBranches + marks.pinnedNames.sorted())
    }

    private var filteredRemotes: [RemoteBranch] {
        (git.state?.remoteBranches ?? []).filter { session.matchesSearch($0.name, $0.subject, $0.author) }
    }

    private var remotes: [RemoteBranchRowModel] {
        guard isShowingMine else { return filteredRemotes.map(remoteModel) }
        return GitMineBranchesMapper.remotes(filteredRemotes, sort: ownership.sort, ownership: ownership.ownership(of:)).map { entry in
            var model = remoteModel(entry.branch)
            model.isCheckingOwner = entry.isChecking
            return model
        }
    }

    private func remoteModel(_ branch: RemoteBranch) -> RemoteBranchRowModel {
        RemoteBranchRowMapper.model(
            for: branch,
            remote: git.remote,
            localBranchNames: git.localBranchNames,
            openPullRequest: openPullRequests.request(forBranch: branch.name),
            ticket: git.gitSettings.ticket(fallbackURL: settings.values.ticketURLTemplate),
            words: words,
            checkoutPath: git.checkoutPath(forBranch:),
            isBuildRunning: build.isRunning,
            isBusy: git.isBusy
        )
    }

    private var content: some View {
        ListState(
            failure: git.state == nil ? git.error.map { error in
                ListMessage.failure("Cannot read the repository", description: error) {
                    Task { await git.refresh() }
                }
            } : nil,
            isLoading: git.state == nil,
            loadingTitle: "Reading git…",
            empty: nil,
            noResultsFor: nil
        ) {
            sectionContent
        }
    }

    @ViewBuilder
    private var sectionContent: some View {
        if git.section == .changes {
            ChangesSection()
        } else if git.section == .hidden {
            HiddenSection()
        } else if git.section == .history || git.section == .reflog {
            HistorySection(showsReflog: git.section == .reflog)
        } else if isShowingMine {
            mineContent
        } else {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    switch git.section {
                    case .local:
                        ForEach(localSections) { section in
                            localSection(section)
                        }
                    case .remote:
                        remoteRows(remotes)
                    case .stash:
                        ForEach(stashRows) { model in
                            stashRow(model)
                            Divider().padding(.leading, Self.dividerInset)
                        }
                    case .history, .reflog, .changes, .hidden:
                        EmptyView()
                    }
                }
                .padding(.bottom, Space.s)
            }
        }
    }

    @ViewBuilder
    private var mineContent: some View {
        let locals = git.section == .local ? mineLocals : []
        let remoteModels = git.section == .remote ? remotes : []
        if locals.isEmpty, remoteModels.isEmpty, ownership.isChecking == false, ownership.hasEmails {
            EmptyStateView(message: mineEmpty)
        } else {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(locals) { model in
                        localRowBlock(model)
                    }
                    remoteRows(remoteModels)
                }
                .padding(.bottom, Space.s)
            }
        }
    }

    private var mineEmpty: ListMessage {
        guard ownership.emails.isEmpty == false else {
            return ListMessage("Your email is unknown", systemImage: "person.crop.circle.badge.questionmark", description: "Set git config user.email, sign in to the code host, or add git.authorEmails in the config.")
        }
        guard session.searchText.isEmpty else { return .noResults(for: session.searchText) }
        return ListMessage("No branches of yours", systemImage: "person.crop.circle", description: "No branch has commits after \(ownership.baseRef) that are all yours.")
    }

    @ViewBuilder
    private func remoteRows(_ models: [RemoteBranchRowModel]) -> some View {
        ForEach(models) { model in
            remoteRow(model)
            Divider().padding(.leading, Self.dividerInset)
        }
    }

    @ViewBuilder
    private func localSection(_ section: LocalBranchSectionModel) -> some View {
        let isMerged = section.id == .merged
        let isCollapsed = isMerged && git.isMergedCollapsed && session.searchText.isEmpty
        LocalBranchSectionHeader(
            model: section,
            isCollapsed: isCollapsed,
            cleanup: isMerged ? BranchCleanupMapper.model(for: cleanupCandidates, kept: [git.baseName] + git.gitSettings.protectedBranches) : nil,
            progressText: isMerged ? git.bulkDelete.map(BranchCleanupMapper.progressText) : nil,
            onToggle: isMerged ? { git.isMergedCollapsed.toggle() } : nil,
            onCleanUp: { git.deleteBranches(cleanupCandidates, forceGone: $0) }
        )
        if isCollapsed == false {
            ForEach(section.rows) { model in
                localRowBlock(model)
            }
        }
    }

    @ViewBuilder
    private func localRowBlock(_ model: LocalBranchRowModel) -> some View {
        localRow(model)
        if editingMarkName == model.name {
            BranchMarkEditor(
                branch: model.name,
                draft: BranchMarkDraft(mark: marks.mark(for: model.name)),
                knownLabels: marks.knownLabels,
                onCancel: { editingMarkName = nil },
                onSave: { labels, note in
                    marks.setLabels(labels, note: note, for: model.name)
                    editingMarkName = nil
                }
            )
            .padding(.horizontal, Space.gutter)
            .padding(.bottom, Space.s)
        }
        if let pending = configActions.pending(in: Placement.gitBranchRow.slot(for: model.name)) {
            ConfigActionPrompt(pending: pending)
                .padding(.horizontal, Space.gutter)
                .padding(.bottom, Space.s)
        }
        if newPullRequest.draft?.origin == .branch(model.name) {
            NewPullRequestForm()
                .padding(.horizontal, Space.gutter)
                .padding(.bottom, Space.s)
        }
        Divider().padding(.leading, Self.dividerInset)
    }

    private func localRow(_ model: LocalBranchRowModel) -> some View {
        LocalBranchRow(
            model: model,
            isConfirmingDelete: confirmingDeleteName == model.name,
            isConfirmingSwitch: confirmingSwitchName == model.name,
            isPickingLaunch: launchBranchName == model.name,
            isShowingExistingPullRequest: pullRequestBranchName == model.name,
            onSwitch: { git.switchTo(model.name, plan: $0) },
            onRequestSwitch: {
                confirmingDeleteName = nil
                pullRequestBranchName = nil
                launchBranchName = nil
                confirmingSwitchName = model.name
            },
            onCancelSwitch: { confirmingSwitchName = nil },
            onUpdate: { update(model.id) },
            onSelectCheckout: { appActions.makeActive(path: $0) },
            onRequestDelete: {
                pullRequestBranchName = nil
                launchBranchName = nil
                confirmingDeleteName = model.name
            },
            onCancelDelete: { confirmingDeleteName = nil },
            onDelete: { force in delete(model.id, force: force) },
            onRequestPullRequest: {
                confirmingDeleteName = nil
                launchBranchName = nil
                guard model.existingPullRequest != nil else {
                    appActions.startPullRequest(branch: model.name, origin: .branch(model.name))
                    return
                }
                pullRequestBranchName = model.name
            },
            onCancelPullRequest: { pullRequestBranchName = nil },
            onRequestLaunch: {
                confirmingDeleteName = nil
                pullRequestBranchName = nil
                launchBranchName = model.name
            },
            onCancelLaunch: { launchBranchName = nil },
            onConfigAction: { id in
                configActions.request(
                    id: id,
                    item: ActionItemContext(branch: model.name, worktreePath: model.worktreePath, rowID: model.name),
                    slot: Placement.gitBranchRow.slot(for: model.name)
                )
            },
            onTogglePin: { marks.togglePin(model.name) },
            onEditMark: {
                confirmingDeleteName = nil
                pullRequestBranchName = nil
                launchBranchName = nil
                editingMarkName = model.name
            }
        )
    }

    private func stashRow(_ model: StashRowModel) -> some View {
        StashRow(
            model: model,
            onToggle: { stash(model.id).map(history.toggleStash) },
            onToggleFile: { path in
                guard let file = history.files[model.hash]?.first(where: { $0.path == path }) else { return }
                history.toggleFile(file, of: model.hash)
            },
            onApply: { stash(model.id).map(git.apply) },
            onPop: { stash(model.id).map(git.pop) },
            onDrop: { stash(model.id).map(git.drop) },
            onBranch: { name in stash(model.id).map { git.branch(from: $0, name: name) } }
        )
    }

    private func stashExpansion(_ stash: GitStash) -> CommitRowMapper.Expansion? {
        guard history.expandedRow == CommitHistoryStore.stashRowID(stash) else { return nil }
        return CommitRowMapper.Expansion(files: history.files[stash.hash], error: history.fileErrors[stash.hash], expandedFiles: history.expandedFiles, diffs: history.diffs, syntaxColors: settings.values.diffSyntaxColors)
    }

    private func stash(_ id: GitStash.ID) -> GitStash? {
        git.stashes.first { $0.id == id }
    }

    private func remoteRow(_ model: RemoteBranchRowModel) -> some View {
        RemoteBranchRow(model: model) {
            guard let branch = git.state?.remoteBranches.first(where: { $0.id == model.id }) else { return }
            git.checkOut(branch)
        }
    }

    private func update(_ id: GitBranch.ID) {
        guard let branch = localBranch(id) else { return }
        git.update(branch)
    }

    private func delete(_ id: GitBranch.ID, force: Bool) {
        guard let branch = localBranch(id) else { return }
        git.delete(branch, force: force)
    }

    private func localBranch(_ id: GitBranch.ID) -> GitBranch? {
        git.state?.localBranches.first { $0.id == id }
    }
}

#Preview {
    GitView()
        .previewEnvironment()
}
