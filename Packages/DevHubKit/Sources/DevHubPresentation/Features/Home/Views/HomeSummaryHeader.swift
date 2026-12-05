import SwiftUI
import DevHubDomain
import DevHubUI

struct HomeSummaryHeader: View {
    @Environment(ProjectSession.self) private var session
    @Environment(WorkContext.self) private var context
    @Environment(WorktreesStore.self) private var worktrees
    @Environment(BranchStatusStore.self) private var branchStatus
    @Environment(KeepAwakeStore.self) private var keepAwake
    @Environment(AppActions.self) private var appActions
    @Environment(\.codeHostWords) private var words

    var body: some View {
        let model = summary
        VStack(alignment: .leading, spacing: Space.m) {
            HStack(alignment: .top, spacing: Space.s) {
                titleBlock(model)
                Spacer(minLength: Space.s)
                icons(model)
                HomeKeepAwakeChip(
                    model: KeepAwakeCardMapper.model(isActive: keepAwake.isActive, keepsDisplayOn: keepAwake.keepsDisplayOn, heldReason: keepAwake.heldReason),
                    toggle: { keepAwake.toggle() },
                    toggleDisplay: { keepAwake.toggleDisplay() }
                )
            }
            BranchPathView(status: branchStatus.context, style: .full)
        }
        .padding(Space.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(CardBackground())
    }

    private var summary: HomeSummaryModel {
        HomeSummaryMapper.model(
            projectName: session.selectedProject.name,
            checkoutPath: context.checkoutPath,
            branch: context.currentBranch,
            label: WorkContextLabelMapper.label(of: context, worktrees: worktrees),
            words: words
        )
    }

    private func titleBlock(_ model: HomeSummaryModel) -> some View {
        VStack(alignment: .leading, spacing: Space.xs) {
            Text(model.name)
                .font(Typo.title)
                .lineLimit(1)
                .hintWhenTruncated(model.name)
            HStack(spacing: Space.xs) {
                Image(systemName: model.checkoutIcon)
                    .font(Typo.meta.weight(.semibold))
                    .foregroundStyle(model.checkoutTint.color)
                Text(model.pathText)
                    .font(Typo.mono)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .copyOnClick(model.path, label: model.path)
            }
            .hint(model.checkoutHint)
        }
    }

    private func icons(_ model: HomeSummaryModel) -> some View {
        HStack(spacing: Space.xs / 2) {
            IconButton(systemImage: "folder", help: model.finderHint) {
                appActions.openInFinder(path: model.path)
            }
            IconButton(systemImage: "hammer", help: model.xcodeHint) {
                appActions.openInXcode(path: model.path)
            }
            IconButton(systemImage: "terminal", help: model.terminalHint) {
                appActions.openTerminal(at: model.path)
            }
            AILaunchPoint(request: model.launchRequest, largestForm: .icon)
            IconButton(systemImage: "link", help: model.hostHint) {
                appActions.openRepository()
            }
        }
    }
}

#Preview {
    HomeSummaryHeader()
        .padding(Space.gutter)
        .frame(width: 720)
        .previewEnvironment()
}
