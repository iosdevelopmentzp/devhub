import SwiftUI
import DevHubUI

struct PullRequestDetailsConversationCard: View {
    let loaded: PullRequestDetailsModel.Loaded
    let actions: PullRequestDetailActions

    private static var avatarSide: CGFloat { CommentBubbleMetrics.avatarSide(isCompact: false) }

    var body: some View {
        SectionCard("Conversation", systemImage: "bubble.left.and.bubble.right", count: loaded.threadCount > 0 ? "\(loaded.threadCount)" : nil, isExpanded: nil) {
            if let launch = loaded.threadsLaunch {
                AILaunchPoint(request: launch)
            }
        } content: {
            VStack(alignment: .leading, spacing: Space.l) {
                if loaded.threadCount == 0 {
                    Text(loaded.threadsTitle)
                        .font(Typo.meta)
                        .foregroundStyle(.secondary)
                }
                if loaded.threads.isEmpty == false {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(loaded.threads) { thread in
                            ReviewThreadRow(
                                model: thread,
                                isCompact: false,
                                onShowInDiff: { actions.showInDiff(thread.id) },
                                onOpenFile: { actions.openFile(thread.filePath ?? "", thread.line) },
                                onResolve: { actions.resolveThread(thread.id) },
                                onReply: { actions.reply(thread.id, $0) }
                            )
                        }
                    }
                    .padding(.horizontal, -Space.gutter)
                }
                HStack(alignment: .top, spacing: Space.s) {
                    if let avatarName = loaded.commentBox.avatarName {
                        Avatar(name: avatarName, size: Self.avatarSide)
                    }
                    PullRequestCommentBox(model: loaded.commentBox, onSave: actions.setCommentDraft, onSend: actions.sendComment)
                        .id(loaded.commentBox.requestID)
                }
            }
        }
    }
}

#Preview {
    if case .loaded(let loaded) = PullRequestDetailsModel.preview.content {
        PullRequestDetailsConversationCard(loaded: loaded, actions: .preview)
            .previewEnvironment()
            .padding()
            .frame(width: 640)
    }
}
