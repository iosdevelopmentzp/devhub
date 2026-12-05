import SwiftUI
import DevHubUI

struct ReviewThreadRow: View {
    @Environment(AppActions.self) private var appActions
    @Environment(\.codeHostWords) private var words

    let model: ReviewThreadRowModel
    let isCompact: Bool
    let onShowInDiff: () -> Void
    let onOpenFile: () -> Void
    let onResolve: () -> Void
    let onReply: (_ body: String) -> Void

    @State private var showsAllReplies = false
    @State private var isReplying = false
    @State private var replyText = ""

    private static let replyPromptWidth: CGFloat = 260

    var body: some View {
        RowContainer(verticalPadding: Space.s) { isHovered in
            CommentThread(isResolved: model.isResolved) {
                header(isHovered: isHovered)
            } content: {
                bubble(author: model.author, time: model.timeText, isOwn: model.isOwn, paragraphs: model.paragraphs)
                replies
            } footer: {
                if model.isResolved == false {
                    footer
                }
            }
        }
    }

    private func header(isHovered: Bool) -> some View {
        HStack(spacing: Space.xs) {
            if let location = model.location {
                placeChip(location)
            } else {
                PlainTag("General comment", systemImage: "text.bubble")
            }
            HoverActions(isVisible: isHovered, count: hoverActionCount, spacing: 2) {
                if model.filePath != nil {
                    IconButton(systemImage: "arrow.up.forward.app", help: "Open the file in the editor at this line, from the branch's checkout or the main checkout", action: onOpenFile)
                }
                if model.noteURL != nil {
                    IconButton(systemImage: "globe", help: "Open this thread in \(words.name)") {
                        appActions.open(model.noteURL)
                    }
                }
            }
        }
    }

    private func placeChip(_ location: String) -> some View {
        Button(action: model.canShowInDiff ? onShowInDiff : onOpenFile) {
            Label(location, systemImage: model.canShowInDiff ? "arrow.down.forward.circle" : "doc.text")
                .font(Typo.mono)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
                .padding(.horizontal, Space.s)
                .padding(.vertical, 2)
                .background(Theme.subtle, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: Radius.small, style: .continuous).strokeBorder(Theme.border))
        }
        .buttonStyle(.plain)
        .hint(placeHint)
    }

    private var placeHint: String {
        let place = model.locationHint ?? model.location ?? ""
        return model.canShowInDiff ? "\(place). Click to show the line in the diff." : "\(place). Click to open the file in the editor."
    }

    private var hoverActionCount: Int {
        (model.filePath == nil ? 0 : 1) + (model.noteURL == nil ? 0 : 1)
    }

    @ViewBuilder
    private var replies: some View {
        if let hiddenRepliesTitle = model.hiddenRepliesTitle, showsAllReplies == false {
            Button(hiddenRepliesTitle) {
                showsAllReplies = true
            }
            .buttonStyle(LinkButtonStyle(.accent, weight: .medium))
            .fixedSize()
            .padding(.leading, CommentBubbleMetrics.avatarSide(isCompact: isCompact) + Space.s)
        } else {
            ForEach(model.replies) { reply in
                bubble(author: reply.author, time: reply.timeText, isOwn: reply.isOwn, paragraphs: reply.paragraphs)
            }
        }
    }

    private func bubble(author: String, time: String?, isOwn: Bool, paragraphs: [AttributedString]) -> some View {
        CommentBubble(author: author, time: time, isOwn: isOwn, isCompact: isCompact) {
            VStack(alignment: .leading, spacing: Space.xs + 2) {
                ForEach(paragraphs.indices, id: \.self) { index in
                    Text(paragraphs[index])
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private var footer: some View {
        HStack(alignment: .top, spacing: Space.s) {
            if isReplying {
                StableHeight {
                    replyField
                }
            } else {
                Button {
                    isReplying = true
                } label: {
                    Text("Reply…")
                        .font(Typo.meta)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, Space.s)
                        .padding(.vertical, Space.xs)
                        .frame(maxWidth: Self.replyPromptWidth, alignment: .leading)
                        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: Radius.control, style: .continuous).strokeBorder(Theme.border))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .hint("Reply in this thread")
                Spacer(minLength: Space.s)
            }
            if model.isBusy {
                ProgressView()
                    .controlSize(.small)
            }
            if let launch = model.launch, isReplying == false {
                AILaunchPoint(request: launch, largestForm: isCompact ? .icon : .short)
                    .controlSize(.small)
            }
            if isReplying == false {
                Button("Resolve", systemImage: "checkmark.circle", action: onResolve)
                    .controlSize(.small)
                    .fixedSize()
                    .disabled(model.isBusy)
                    .hint("Resolve this thread on \(words.name)")
            }
        }
    }


    private var replyField: some View {
        HStack(alignment: .top, spacing: Space.s) {
            TextField("Reply…", text: $replyText, axis: .vertical)
                .textFieldStyle(.roundedBorder)
                .font(Typo.label)
                .lineLimit(1...6)
            Button("Send") {
                onReply(replyText)
                replyText = ""
                isReplying = false
            }
            .controlSize(.small)
            .disabled(replyText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || model.isBusy)
            Button("Cancel") {
                replyText = ""
                isReplying = false
            }
            .controlSize(.small)
        }
    }
}

#Preview {
    VStack(alignment: .leading, spacing: Space.l) {
        ReviewThreadRow(model: .preview, isCompact: false, onShowInDiff: {}, onOpenFile: {}, onResolve: {}, onReply: { _ in })
        ReviewThreadRow(model: { var resolved = ReviewThreadRowModel.preview; resolved.isResolved = true; return resolved }(), isCompact: false, onShowInDiff: {}, onOpenFile: {}, onResolve: {}, onReply: { _ in })
        ReviewThreadRow(model: .preview, isCompact: true, onShowInDiff: {}, onOpenFile: {}, onResolve: {}, onReply: { _ in })
    }
    .previewEnvironment()
    .padding()
    .frame(width: 600)
}
