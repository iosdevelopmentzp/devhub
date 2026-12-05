import SwiftUI
import DevHubDomain
import DevHubUI

struct RemoteBranchRow: View {
    @Environment(Toaster.self) private var toaster
    @Environment(AppActions.self) private var appActions
    @Environment(\.codeHostWords) private var words

    let model: RemoteBranchRowModel
    let onCheckOut: () -> Void

    var body: some View {
        RowContainer(verticalPadding: 7) { isHovered in
            row(isHovered: isHovered)
        }
        .contextMenu {
            Button("Check Out", systemImage: "arrow.right.circle") { onCheckOut() }
            Button("Build & Run on Target", systemImage: "play.fill") { appActions.buildAndRun(branch: model.remoteName) }
            Button("Create Worktree", systemImage: "plus.rectangle.on.folder") { appActions.createWorktree(branch: model.remoteName) }
            Divider()
            Button("Copy Name", systemImage: "doc.on.doc") { toaster.copy(model.localName) }
            Button("Open on Web", systemImage: "globe") { appActions.openBranchOnWeb(model.remoteName) }
            if let pullRequest = model.pullRequest {
                Button("Show \(words.requestTitle)", systemImage: "arrow.triangle.pull") { appActions.showPullRequest(iid: pullRequest.iid) }
                Button(words.openRequestTitle, systemImage: "globe") { appActions.open(pullRequest.webURL) }
                Button("Copy Link with Title", systemImage: "text.bubble") { toaster.copy(pullRequest.linkText, label: "Link with title") }
            } else {
                Button("New \(words.requestTitle)", systemImage: "arrow.triangle.pull") { appActions.openNewPullRequest(for: model.remoteName) }
            }
        }
    }

    private func row(isHovered: Bool) -> some View {
        HStack(alignment: .top, spacing: Space.s + 2) {
            Image(systemName: "icloud")
                .foregroundStyle(.secondary)
                .frame(width: 16)
                .padding(.top, 2)
                .hint("Branch on the remote")
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: Space.s - 2) {
                    Text(model.localName)
                        .font(Typo.rowTitle)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .layoutPriority(1)
                        .copyOnClick(model.localName, label: model.localName)
                    if model.isCheckingOwner {
                        ProgressView()
                            .controlSize(.mini)
                            .hint("Reading the authors of this branch")
                    }
                }
                if model.hasFacts {
                    FlowLayout(spacing: Space.s, lineSpacing: 2) {
                        ForEach(model.facts, id: \.self) { tag in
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
                HStack(spacing: Space.s - 2) {
                    if let dateText = model.dateText {
                        Text(dateText)
                            .fixedSize()
                    }
                    Text(model.author)
                        .fixedSize()
                    Text(model.subject)
                        .lineLimit(1)
                        .copyOnClick(model.subject, label: model.subject)
                }
                .font(Typo.meta)
                .foregroundStyle(.secondary)
            }
            Spacer(minLength: Space.xs)
        }
        .overlay(alignment: .topTrailing) {
            HStack(spacing: 2) {
                IconButton(systemImage: "arrow.right.circle", help: model.checkOutHint) {
                    onCheckOut()
                }
                IconButton(systemImage: "play.fill", help: "Build & Run this branch on the target simulator (uses or creates a worktree)", tint: Tint.green.color) {
                    appActions.buildAndRun(branch: model.remoteName)
                }
                .disabled(model.canBuild == false)
                IconButton(systemImage: "plus.rectangle.on.folder", help: "Create a worktree for this branch") {
                    appActions.createWorktree(branch: model.remoteName)
                }
                .disabled(model.canCreateWorktree == false)
                IconButton(systemImage: "globe", help: "Open on the web") {
                    appActions.openBranchOnWeb(model.remoteName)
                }
            }
            .padding(.leading, Space.s)
            .background(Theme.hover)
            .background(Theme.surface)
            .disabled(model.areActionsEnabled == false)
            .opacity(isHovered ? 1 : 0)
            .allowsHitTesting(isHovered)
        }
    }
}

#Preview {
    RemoteBranchRow(model: .preview, onCheckOut: {})
        .previewEnvironment()
}
