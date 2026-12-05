import SwiftUI
import DevHubDomain
import DevHubUI

struct ContextChip: View {
    @Environment(ProjectSession.self) private var session
    @Environment(WorkContext.self) private var context
    @Environment(WorktreesStore.self) private var worktrees
    @Environment(BranchStatusStore.self) private var branchStatus
    @Environment(AILaunchStore.self) private var launcher
    @Environment(AppActions.self) private var appActions

    @State private var isHovered = false

    static let maximumWidth: CGFloat = 300

    var body: some View {
        let status = branchStatus.context
        let model = ContextChipMapper.model(label: WorkContextLabelMapper.label(of: context, worktrees: worktrees), operation: status.local?.operation)
        HStack(spacing: Space.xs) {
            Menu {
                menuContent
            } label: {
                label(model)
            }
            .menuStyle(.button)
            .buttonStyle(.plain)
            .menuIndicator(.hidden)
            .onHover { isHovered = $0 }
            .hint(model.hint)
            BranchPathView(status: status, style: .marks)
                .fixedSize()
        }
        .frame(maxWidth: Self.maximumWidth, alignment: .leading)
    }

    private func label(_ model: ContextChipModel) -> some View {
        HStack(spacing: Space.xs) {
            Image(systemName: model.icon)
                .font(Typo.meta.weight(.semibold))
                .foregroundStyle(model.tint.color)
            Text(model.title)
                .font(Typo.rowTitle)
                .foregroundStyle(model.tint == .orange ? model.tint.color : Color.primary)
                .lineLimit(1)
                .truncationMode(.middle)
            if let operation = model.operation {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(Typo.micro)
                    .foregroundStyle(Tint.red.color)
                    .accessibilityLabel(operation)
            }
            Image(systemName: "chevron.up.chevron.down")
                .font(Typo.micro)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, Space.xs)
        .padding(.vertical, Space.xs)
        .background(isHovered ? Theme.hover : .clear, in: RoundedRectangle(cornerRadius: Radius.row, style: .continuous))
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private var menuContent: some View {
        let menu = ContextChipMapper.menu(
            projectName: session.selectedProject.name,
            worktrees: worktrees.worktrees,
            activePath: context.checkoutPath,
            canViewBranches: false,
            canStartAI: launcher.settings(for: .session).isEnabled
        )
        Section(menu.header) {
            ForEach(menu.checkouts) { row in
                Button {
                    appActions.makeActive(path: row.id)
                } label: {
                    Label(row.title, systemImage: row.icon)
                }
                .disabled(row.isEnabled == false)
            }
        }
        Divider()
        ForEach(menu.branchActions) { action in
            button(action)
        }
        Divider()
        ForEach(menu.openActions) { action in
            if let entry = action.aiEntry {
                AILaunchMenuItems(request: AILaunchRequestMapper.session(path: context.checkoutPath, branch: context.currentBranch), entries: [entry], onCheckFirst: {})
            } else {
                button(action)
            }
        }
    }

    private func button(_ action: ContextChipAction) -> some View {
        Button {
            perform(action)
        } label: {
            Label(action.title, systemImage: action.icon)
        }
    }

    private func perform(_ action: ContextChipAction) {
        let path = context.checkoutPath
        switch action {
        case .switchBranch:
            appActions.openSwitchBranch()
        case .viewAnotherBranch:
            break
        case .newWorktree:
            appActions.showNewWorktree()
        case .openInFinder:
            appActions.openInFinder(path: path)
        case .openInTerminal:
            appActions.openTerminal(at: path)
        case .startAI:
            break
        case .openInXcode:
            appActions.openInXcode(path: path)
        }
    }
}

#Preview {
    ContextChip()
        .padding(Space.gutter)
        .previewEnvironment()
}
