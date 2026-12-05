import SwiftUI

package struct CommentBubble<Trailing: View, Content: View>: View {
    private let author: String
    private let time: String?
    private let isOwn: Bool
    private let isCompact: Bool
    private let trailing: Trailing
    private let content: Content

    package init(
        author: String,
        time: String?,
        isOwn: Bool,
        isCompact: Bool,
        @ViewBuilder trailing: () -> Trailing,
        @ViewBuilder content: () -> Content
    ) {
        self.author = author
        self.time = time
        self.isOwn = isOwn
        self.isCompact = isCompact
        self.trailing = trailing()
        self.content = content()
    }

    package var body: some View {
        HStack(alignment: .top, spacing: Space.s) {
            Avatar(name: author, size: avatarSide)
            VStack(alignment: .leading, spacing: Space.xs) {
                authorLine
                    .frame(minHeight: avatarSide)
                content
                    .font(Typo.body)
                    .lineSpacing(Typo.bodyLineSpacing)
                    .textSelection(.enabled)
                    .padding(.horizontal, isCompact ? Space.s : Space.m)
                    .padding(.vertical, isCompact ? Space.xs + 2 : Space.s)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(isOwn ? Theme.accentSoft : Theme.subtle, in: RoundedRectangle(cornerRadius: Radius.bubble, style: .continuous))
            }
        }
    }

    private var avatarSide: CGFloat {
        CommentBubbleMetrics.avatarSide(isCompact: isCompact)
    }

    private var authorLine: some View {
        HStack(spacing: Space.xs + 1) {
            Text(author)
                .font(Typo.label.weight(.semibold))
                .lineLimit(1)
            if let time {
                Text("·")
                    .foregroundStyle(.tertiary)
                Text(time)
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: Space.xs)
            trailing
        }
    }
}

package extension CommentBubble where Trailing == EmptyView {

    init(author: String, time: String?, isOwn: Bool, isCompact: Bool, @ViewBuilder content: () -> Content) {
        self.init(author: author, time: time, isOwn: isOwn, isCompact: isCompact) {
            EmptyView()
        } content: {
            content()
        }
    }
}

#Preview {
    VStack(alignment: .leading, spacing: Space.l) {
        CommentBubble(author: "alex", time: "2 hr. ago", isOwn: false, isCompact: false) {
            IconButton(systemImage: "arrowshape.turn.up.left", help: "Reply") {}
        } content: {
            VStack(alignment: .leading, spacing: 6) {
                Text("Can we move this check into the policy? The store should not know about the host.")
                Text("The second paragraph stays in the same bubble.")
            }
        }
        CommentBubble(author: "sam", time: "1 hr. ago", isOwn: true, isCompact: true) {
            Text("Done, moved it.")
        }
    }
    .padding()
    .frame(width: 520)
    .background(Theme.surface)
}
