import SwiftUI
import DevHubDomain
import DevHubUI

struct LocalBranchRow: View {
    @Environment(Toaster.self) private var toaster
    @Environment(AppActions.self) private var appActions
    @Environment(\.codeHostWords) private var words

    let model: LocalBranchRowModel
    let isConfirmingDelete: Bool
    let isConfirmingSwitch: Bool
    let isPickingLaunch: Bool
    let isShowingExistingPullRequest: Bool
    let onSwitch: (SwitchBranchUseCase.Plan) -> Void
    let onRequestSwitch: () -> Void
    let onCancelSwitch: () -> Void
    let onUpdate: () -> Void
    let onSelectCheckout: (String) -> Void
    let onRequestDelete: () -> Void
    let onCancelDelete: () -> Void
    let onDelete: (_ force: Bool) -> Void
    let onRequestPullRequest: () -> Void
    let onCancelPullRequest: () -> Void
    let onRequestLaunch: () -> Void
    let onCancelLaunch: () -> Void
    let onConfigAction: (ConfigActionItemModel.ID) -> Void
    let onTogglePin: () -> Void
    let onEditMark: () -> Void

    @State private var force = false

    var body: some View {
        RowContainer(verticalPadding: 7) { isHovered in
            row(isHovered: isHovered)
        }
        .contextMenu { menu }
    }

    private func row(isHovered: Bool) -> some View {
        VStack(alignment: .leading, spacing: Space.s - 2) {
            HStack(alignment: .top, spacing: Space.s + 2) {
                Image(systemName: model.icon)
                    .foregroundStyle(model.usesAccentIcon ? Color.accentColor : .secondary)
                    .frame(width: 16)
                    .padding(.top, 2)
                    .hint(model.iconHint)
                VStack(alignment: .leading, spacing: 3) {
                    titleLine
                    if model.hasFacts {
                        factsLine
                    }
                    HStack(spacing: Space.s - 2) {
                        if let dateText = model.dateText {
                            Text(dateText)
                                .fixedSize()
                        }
                        Text(model.subject)
                            .lineLimit(1)
                            .copyOnClick(model.subject, label: model.subject)
                    }
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
                    if let note = model.note {
                        noteLine(note)
                    }
                }
                Spacer(minLength: Space.xs)
            }
            .overlay(alignment: .topTrailing) {
                actions(isVisible: isHovered && isShowingInlinePanel == false)
            }
            if isConfirmingDelete {
                deleteConfirmation
            }
            if isConfirmingSwitch, let message = model.switchConfirmation {
                InlineConfirmation(
                    message,
                    confirmTitle: "Stash & Switch",
                    confirmRole: nil,
                    systemImage: "tray.and.arrow.down",
                    tint: Tint.orange.color,
                    onCancel: onCancelSwitch,
                    onConfirm: {
                        onCancelSwitch()
                        onSwitch(.stashSwitchPop)
                    }
                ) {
                    Button("Switch Anyway") {
                        onCancelSwitch()
                        onSwitch(.switchOnly)
                    }
                }
            }
            if isPickingLaunch {
                LaunchPicker(subject: model.name, onCancel: onCancelLaunch, onRun: { appActions.buildAndRun(branch: model.name, on: $0) })
            }
            if isShowingExistingPullRequest, let existing = model.existingPullRequest {
                InlineConfirmation(
                    existing.message,
                    confirmTitle: existing.openTitle,
                    confirmRole: nil,
                    systemImage: "arrow.triangle.pull",
                    tint: Tint.blue.color,
                    onCancel: onCancelPullRequest,
                    onConfirm: {
                        onCancelPullRequest()
                        appActions.open(existing.url)
                    }
                )
            }
        }
    }

    private var titleLine: some View {
        HStack(spacing: Space.s - 2) {
            Text(model.name)
                .font(Typo.rowTitle)
                .lineLimit(1)
                .truncationMode(.middle)
                .layoutPriority(1)
                .copyOnClick(model.name, label: model.name)
            if model.isPinned {
                Image(systemName: "star.fill")
                    .font(Typo.micro)
                    .foregroundStyle(Tint.yellow.color)
                    .hint("Pinned")
            }
            if model.isCheckingOwner {
                ProgressView()
                    .controlSize(.mini)
                    .hint("Reading the authors of this branch")
            }
            if let status = model.status {
                StatusBadge(model: status)
            }
        }
    }

    private var factsLine: some View {
        FlowLayout(spacing: Space.s, lineSpacing: 2) {
            ForEach(model.facts + model.labels, id: \.self) { tag in
                ModelTag(model: tag, isPlain: true)
            }
            if let pullRequest = model.pullRequest {
                BranchPullRequestTags(model: pullRequest)
            }
            if let ticket = model.ticket {
                TicketChip(model: ticket, isPlain: true)
            }
        }
    }

    private func actions(isVisible: Bool) -> some View {
        HStack(spacing: 2) {
            IconButton(systemImage: model.pinIcon, help: model.pinHint, tint: Tint.yellow.color) {
                onTogglePin()
            }
            IconButton(systemImage: "arrow.right.circle", help: model.switchHint) {
                requestSwitch()
            }
            .disabled(model.canSwitch == false)
            IconButton(systemImage: "arrow.down.circle", help: "Update: fast-forward from the remote without switching") {
                onUpdate()
            }
            .disabled(model.canUpdate == false)
            IconButton(systemImage: "play.fill", help: "Build & Run this branch: choose the simulator, environment and device ID first (uses or creates a worktree)", tint: Tint.green.color) {
                onRequestLaunch()
            }
            .disabled(model.canBuild == false)
            IconButton(systemImage: "plus.rectangle.on.folder", help: "Create a worktree for this branch") {
                appActions.createWorktree(branch: model.name)
            }
            .disabled(model.canCreateWorktree == false)
            IconButton(systemImage: "arrow.triangle.pull", help: model.pullRequestHint, tint: model.pullRequestIconTint?.color ?? .primary) {
                onRequestPullRequest()
            }
            .disabled(model.canOpenPullRequest == false)
            IconButton(systemImage: "trash", help: "Delete the local branch", tint: Tint.red.color) {
                onRequestDelete()
            }
            .disabled(model.canDelete == false)
        }
        .padding(.leading, Space.s)
        .background(Theme.hover)
        .background(Theme.surface)
        .disabled(model.areActionsEnabled == false)
        .opacity(isVisible ? 1 : 0)
        .allowsHitTesting(isVisible)
    }

    private func noteLine(_ note: String) -> some View {
        Button(action: onEditMark) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Image(systemName: "note.text")
                    .foregroundStyle(.secondary)
                Text(note)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
            .font(Typo.meta)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .hint("Edit the note")
    }

    private var isShowingInlinePanel: Bool {
        isConfirmingDelete || isConfirmingSwitch || isPickingLaunch || isShowingExistingPullRequest
    }

    private func requestSwitch() {
        guard model.switchConfirmation != nil else {
            onSwitch(.switchOnly)
            return
        }
        onRequestSwitch()
    }

    private var deleteConfirmation: some View {
        InlineConfirmation(
            model.deleteMessage,
            confirmTitle: "Delete",
            confirmRole: .destructive,
            onCancel: onCancelDelete,
            onConfirm: {
                onCancelDelete()
                onDelete(force)
            }
        ) {
            if model.showsForceToggle {
                Toggle("Force (-D)", isOn: $force)
                    .toggleStyle(.checkbox)
                    .font(Typo.meta)
            }
        }
    }

    @ViewBuilder
    private var menu: some View {
        Button("Switch", systemImage: "arrow.right.circle") { requestSwitch() }
            .disabled(model.canSwitch == false)
        Button("Update (fast-forward)", systemImage: "arrow.down.circle") { onUpdate() }
            .disabled(model.canUpdate == false)
        Button("Build & Run…", systemImage: "play.fill") { onRequestLaunch() }
            .disabled(model.canBuild == false)
        Button("Build & Run on Target Now", systemImage: "play.fill") { appActions.buildAndRun(branch: model.name) }
            .disabled(model.canBuild == false)
        if let path = model.worktreePath {
            Button("Open Worktree in Terminal", systemImage: "terminal") { appActions.openTerminal(at: path) }
            Button("Make Active", systemImage: "scope") { onSelectCheckout(path) }
                .disabled(model.canMakeActive == false)
        } else {
            Button("Create Worktree", systemImage: "plus.rectangle.on.folder") { appActions.createWorktree(branch: model.name) }
        }
        Divider()
        Button(model.pinMenuTitle, systemImage: model.pinIcon) { onTogglePin() }
        Button(model.markMenuTitle, systemImage: "tag") { onEditMark() }
        Divider()
        Button("Copy Name", systemImage: "doc.on.doc") { toaster.copy(model.name) }
        Button("Open on Web", systemImage: "globe") { appActions.openBranchOnWeb(model.name) }
        Button(model.pullRequestMenuTitle, systemImage: "arrow.triangle.pull") { onRequestPullRequest() }
            .disabled(model.canOpenPullRequest == false)
        if let pullRequest = model.pullRequest {
            Button(words.openRequestTitle, systemImage: "globe") { appActions.open(pullRequest.webURL) }
            Button("Copy Link with Title", systemImage: "text.bubble") { toaster.copy(pullRequest.linkText, label: "Link with title") }
        }
        Divider()
        ConfigActionMenuItems(items: model.configActions, onRun: onConfigAction)
        Divider()
        Button("Delete…", systemImage: "trash", role: .destructive) { onRequestDelete() }
            .disabled(model.canDelete == false)
    }
}

#Preview {
    LocalBranchRow(
        model: .preview,
        isConfirmingDelete: false,
        isConfirmingSwitch: false,
        isPickingLaunch: false,
        isShowingExistingPullRequest: false,
        onSwitch: { _ in },
        onRequestSwitch: {},
        onCancelSwitch: {},
        onUpdate: {},
        onSelectCheckout: { _ in },
        onRequestDelete: {},
        onCancelDelete: {},
        onDelete: { _ in },
        onRequestPullRequest: {},
        onCancelPullRequest: {},
        onRequestLaunch: {},
        onCancelLaunch: {},
        onConfigAction: { _ in },
        onTogglePin: {},
        onEditMark: {}
    )
    .previewEnvironment()
}
