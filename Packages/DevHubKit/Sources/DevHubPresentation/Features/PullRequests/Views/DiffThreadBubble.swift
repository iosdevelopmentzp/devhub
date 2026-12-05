import SwiftUI
import DevHubUI

struct DiffThreadBubble: View {
    let model: DiffThreadModel
    let onToggle: () -> Void
    let onOpenFile: () -> Void
    let onResolve: () -> Void
    let onReply: (_ body: String) -> Void

    private static let codeIndent: CGFloat = 76

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            foldLine
            if model.isOpen {
                ReviewThreadRow(model: model.thread, isCompact: true, onShowInDiff: {}, onOpenFile: onOpenFile, onResolve: onResolve, onReply: onReply)
            }
        }
        .padding(.vertical, Space.xs)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Radius.row, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Radius.row, style: .continuous).strokeBorder(Theme.border))
        .padding(.leading, Self.codeIndent)
        .padding(.trailing, Space.s)
        .padding(.vertical, Space.xs - 1)
    }

    private var foldLine: some View {
        HStack(spacing: Space.s) {
            Image(systemName: model.isOpen ? "chevron.down" : "chevron.right")
                .font(Typo.micro)
                .foregroundStyle(.secondary)
            if model.isOpen {
                Text("Fold thread")
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
            } else {
                Avatar(name: model.author, size: CommentBubbleMetrics.avatarSide(isCompact: true))
                Text(model.author)
                    .font(Typo.label.weight(.semibold))
                    .lineLimit(1)
                    .fixedSize()
                Text(model.summary)
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                if let replies = model.repliesText {
                    Text("· \(replies)")
                        .font(Typo.meta)
                        .foregroundStyle(.secondary)
                        .fixedSize()
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Space.gutter)
        .padding(.vertical, Space.xs)
        .contentShape(Rectangle())
        .onTapGesture(perform: onToggle)
        .hint(model.isOpen ? "Fold this thread" : "Open this thread to read it, reply or resolve")
    }
}

#Preview {
    VStack {
        DiffThreadBubble(model: .preview, onToggle: {}, onOpenFile: {}, onResolve: {}, onReply: { _ in })
        DiffThreadBubble(model: { var open = DiffThreadModel.preview; open.isOpen = true; return open }(), onToggle: {}, onOpenFile: {}, onResolve: {}, onReply: { _ in })
    }
    .previewEnvironment()
    .frame(width: 640)
}
