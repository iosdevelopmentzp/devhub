import SwiftUI
import DevHubDomain
import DevHubUI

struct GitHeaderActionRow: View {
    let model: GitHeaderModel
    let onAction: (GitHeaderAction) -> Void
    let onConfigAction: (ConfigActionItemModel.ID) -> Void
    let onTerminal: () -> Void
    let onNewPullRequest: (String) -> Void
    let onOpenWeb: (String) -> Void

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Space.s) {
                primary
                pills
                Spacer(minLength: Space.s)
                icons
            }
            VStack(alignment: .leading, spacing: Space.s) {
                HStack(spacing: Space.s) {
                    primary
                    Spacer(minLength: Space.s)
                    icons
                }
                if model.pills.isEmpty == false {
                    pills
                }
            }
        }
        .controlSize(.small)
    }

    @ViewBuilder
    private var primary: some View {
        ForEach(model.primaryActions) { action in
            ActionBarButton(item: item(action), showsTitle: true)
        }
        if model.moreActions.isEmpty == false {
            Menu {
                ForEach(model.moreActions) { action in
                    Button(action.title, systemImage: action.systemImage) { onAction(action.id) }
                        .disabled(action.isDisabled)
                }
            } label: {
                Text("More")
            }
            .menuStyle(.button)
            .fixedSize()
            .hint(model.moreActions.map(\.title).joined(separator: ", "))
        }
    }

    @ViewBuilder
    private var pills: some View {
        if model.pills.isEmpty == false {
            ActionBar(items: model.pills.map { $0.actionItem(priority: 1, onRun: onConfigAction) })
        }
    }

    @ViewBuilder
    private var icons: some View {
        HStack(spacing: 2) {
            IconButton(systemImage: "terminal", help: "Open this checkout in the terminal", action: onTerminal)
            if let branch = model.webBranch {
                IconButton(systemImage: "arrow.triangle.pull", help: model.newPullRequestHint) {
                    onNewPullRequest(branch)
                }
                IconButton(systemImage: "globe", help: model.branchOnWebHint) {
                    onOpenWeb(branch)
                }
            }
        }
        .fixedSize()
    }

    private func item(_ action: GitHeaderActionModel) -> ActionItem {
        ActionItem(action.title, systemImage: action.systemImage, hint: action.hint, priority: 1, isDisabled: action.isDisabled) {
            onAction(action.id)
        }
    }
}

#Preview {
    GitHeaderActionRow(
        model: .preview,
        onAction: { _ in },
        onConfigAction: { _ in },
        onTerminal: {},
        onNewPullRequest: { _ in },
        onOpenWeb: { _ in }
    )
    .padding(Space.gutter)
    .frame(width: 640)
}
