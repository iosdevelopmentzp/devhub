import SwiftUI
import DevHubDomain
import DevHubUI

struct PullRequestRow: View {
    @Environment(AppActions.self) private var appActions
    @Environment(\.codeHostWords) private var words

    let model: PullRequestRowModel
    let isSelected: Bool
    let isNarrow: Bool
    let isPickingLaunch: Bool
    let detailActions: PullRequestDetailActions
    let onToggle: () -> Void
    let onRequestLaunch: () -> Void
    let onCancelLaunch: () -> Void
    let onAction: (PullRequestActionModel.Kind) -> Void
    let onMerge: (_ kind: PullRequestActionModel.Kind, _ squash: Bool, _ removeSourceBranch: Bool) -> Void
    let onLabel: ((String) -> Void)?

    @State private var confirmingMerge: PullRequestActionModel.Kind?
    @State private var isCheckingThreads = false

    static let avatarSide: CGFloat = 24
    static let avatarSpacing: CGFloat = Space.s + 2
    static let textInset: CGFloat = avatarSide + avatarSpacing
    private static let lineSpacing: CGFloat = 3
    private static let stripeWidth: CGFloat = 3

    var body: some View {
        RowContainer(verticalPadding: 7, isHighlighted: isSelected) { isHovered in
            VStack(alignment: .leading, spacing: Space.s) {
                summary(isHovered: isHovered)
                if let kind = confirmingMerge {
                    MergeConfirmation(kind: kind, model: model, onCancel: { confirmingMerge = nil }) { kind, squash, remove in
                        confirmingMerge = nil
                        onMerge(kind, squash, remove)
                    }
                    .padding(.leading, Self.textInset)
                }
                if isPickingLaunch {
                    LaunchPicker(subject: model.sourceBranch, onCancel: onCancelLaunch, onRun: { appActions.buildAndRun(branch: remoteBranch, on: $0) })
                        .padding(.leading, Self.textInset)
                }
            }
        }
        .overlay(alignment: .leading) {
            if model.isNew {
                newStripe
            }
        }
        .contextMenu { menu }
        .popover(isPresented: $isCheckingThreads, arrowEdge: .bottom) {
            if let threads = model.threadsMenu {
                PullRequestRowThreadsCard(menu: threads, onClose: { isCheckingThreads = false })
            }
        }
        .animation(Motion.fold, value: confirmingMerge)
    }

    private func summary(isHovered: Bool) -> some View {
        HStack(alignment: .top, spacing: Self.avatarSpacing) {
            Avatar(name: model.avatarName, size: Self.avatarSide)
                .hint(model.authorHint)
            VStack(alignment: .leading, spacing: Self.lineSpacing) {
                Text(model.title)
                    .font(Typo.rowTitle)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                    .hintWhenTruncated(model.title)
                PullRequestFactsLine(model: model, isNarrow: isNarrow)
                if model.hasTagLine {
                    PullRequestTagsFlow(model: model, onLabel: onLabel)
                        .padding(.top, 2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            PullRequestStatusColumn(model: model.status, pipelineURL: model.pipelineURL)
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: onToggle)
        .overlay(alignment: .topTrailing) {
            trailing(isHovered: isHovered)
                .padding(.trailing, PullRequestStatusColumn.width + Self.avatarSpacing)
        }
    }

    @ViewBuilder
    private func trailing(isHovered: Bool) -> some View {
        if model.isBusy {
            ProgressView()
                .controlSize(.small)
                .frame(width: IconButton.side, height: IconButton.side)
        } else if isNarrow == false {
            hoverActions(isVisible: isHovered && confirmingMerge == nil && isPickingLaunch == false)
        }
    }

    private func hoverActions(isVisible: Bool) -> some View {
        HStack(spacing: 2) {
            ForEach(model.primaryActions) { action in
                IconButton(systemImage: action.systemImage, help: action.hint, tint: action.tint?.color ?? .primary) {
                    perform(action.id)
                }
            }
            IconButton(systemImage: "play.fill", help: "Build & Run the source branch: choose the simulator, environment and device ID first (uses or creates a worktree)", tint: .green) {
                onRequestLaunch()
            }
            .disabled(model.canCheckOut == false)
            if let path = model.worktreePath {
                IconButton(systemImage: "terminal", help: "Open the worktree of the source branch in Terminal") {
                    appActions.openTerminal(at: path)
                }
            } else {
                IconButton(systemImage: "plus.rectangle.on.folder", help: "Create a worktree for the source branch") {
                    appActions.createWorktree(branch: remoteBranch)
                }
                .disabled(model.canCreateWorktree == false)
            }
            IconButton(systemImage: "globe", help: words.openTitle) {
                appActions.open(model.webURL)
            }
            .disabled(model.webURL == nil)
            OverflowMenu {
                menuItems
            }
        }
        .padding(.leading, Space.s)
        .background(isSelected ? Theme.accentSoft : Theme.hover)
        .background(Theme.surface)
        .opacity(isVisible ? 1 : 0)
        .allowsHitTesting(isVisible)
    }

    private var newStripe: some View {
        RoundedRectangle(cornerRadius: Self.stripeWidth / 2, style: .continuous)
            .fill(Color.accentColor)
            .frame(width: Self.stripeWidth)
            .padding(.vertical, Space.s)
            .padding(.leading, 2)
            .hint("Updated since your last visit")
    }

    private var menuItems: some View {
        PullRequestMenuItems(model: model, actions: model.actions, onPerform: perform, onFixThreads: detailActions.fixThreads, onCheckThreads: { isCheckingThreads = true }, onConfigAction: detailActions.runConfigAction)
    }

    private func perform(_ kind: PullRequestActionModel.Kind) {
        guard kind != .merge, kind != .mergeWhenPipelinePasses else {
            confirmingMerge = kind
            return
        }
        onAction(kind)
    }

    @ViewBuilder
    private var menu: some View {
        Button(words.openTitle, systemImage: "globe") { appActions.open(model.webURL) }
        if let openWindow = detailActions.openWindow {
            Button("Open in Window", systemImage: "macwindow", action: openWindow)
        }
        if model.primaryActions.isEmpty == false {
            Divider()
            ForEach(model.primaryActions) { action in
                Button(action.title, systemImage: action.systemImage) { perform(action.id) }
            }
        }
        Divider()
        Button("Build & Run…", systemImage: "play.fill") { onRequestLaunch() }
            .disabled(model.canCheckOut == false)
        Button("Build & Run on Target Now", systemImage: "play.fill") { appActions.buildAndRun(branch: remoteBranch) }
            .disabled(model.canCheckOut == false)
        Button("Create Worktree", systemImage: "plus.rectangle.on.folder") { appActions.createWorktree(branch: remoteBranch) }
            .disabled(model.canCreateWorktree == false)
        Divider()
        menuItems
    }

    private var remoteBranch: String {
        appActions.remoteRef(for: model.sourceBranch)
    }
}

#Preview {
    PullRequestRow(model: .preview, isSelected: false, isNarrow: false, isPickingLaunch: false, detailActions: .preview, onToggle: {}, onRequestLaunch: {}, onCancelLaunch: {}, onAction: { _ in }, onMerge: { _, _, _ in }, onLabel: { _ in })
        .previewEnvironment()
}
