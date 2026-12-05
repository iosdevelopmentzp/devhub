import SwiftUI

package struct CommentThread<Header: View, Content: View, Footer: View>: View {
    private let isResolved: Bool
    private let header: Header
    private let content: Content
    private let footer: Footer

    @State private var isShowingResolved = false

    package init(
        isResolved: Bool,
        @ViewBuilder header: () -> Header,
        @ViewBuilder content: () -> Content,
        @ViewBuilder footer: () -> Footer
    ) {
        self.isResolved = isResolved
        self.header = header()
        self.content = content()
        self.footer = footer()
    }

    package var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            HStack(spacing: Space.s) {
                if isResolved {
                    Label("Resolved", systemImage: "checkmark.circle.fill")
                        .font(Typo.meta.weight(.medium))
                        .foregroundStyle(.green)
                        .fixedSize()
                }
                header
                Spacer(minLength: 0)
                if isResolved {
                    Button(isShowingResolved ? "Hide" : "Show") {
                        isShowingResolved.toggle()
                    }
                    .buttonStyle(LinkButtonStyle(.accent))
                    .fixedSize()
                }
            }
            if isOpen {
                VStack(alignment: .leading, spacing: Space.m) {
                    content
                }
                .background(alignment: .leading) {
                    threadLine
                }
                .opacity(isResolved ? 0.75 : 1)
                footer
                    .padding(.leading, avatarSide + Space.s)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var isOpen: Bool {
        isResolved == false || isShowingResolved
    }

    private var avatarSide: CGFloat {
        CommentBubbleMetrics.avatarSide(isCompact: false)
    }

    private var threadLine: some View {
        Rectangle()
            .fill(Theme.divider)
            .frame(width: CommentBubbleMetrics.lineWidth)
            .padding(.leading, (avatarSide - CommentBubbleMetrics.lineWidth) / 2)
            .padding(.vertical, avatarSide + Space.xs)
    }
}

package extension CommentThread where Footer == EmptyView {

    init(isResolved: Bool, @ViewBuilder header: () -> Header, @ViewBuilder content: () -> Content) {
        self.init(isResolved: isResolved, header: header, content: content) {
            EmptyView()
        }
    }
}

#Preview {
    VStack(alignment: .leading, spacing: Space.l) {
        CommentThread(isResolved: false) {
            PlainTag("Sources/App/LoginView.swift:42", systemImage: "doc.text")
        } content: {
            CommentBubble(author: "alex", time: "2 hr. ago", isOwn: false, isCompact: false) {
                Text("This button needs a hint.")
            }
            CommentBubble(author: "sam", time: "1 hr. ago", isOwn: true, isCompact: false) {
                Text("Added it.")
            }
        } footer: {
            HStack {
                Button("Reply") {}
                Button("Resolve", systemImage: "checkmark") {}
            }
            .controlSize(.small)
        }
        CommentThread(isResolved: true) {
            PlainTag("Sources/App/Store.swift:7", systemImage: "doc.text")
        } content: {
            CommentBubble(author: "kim", time: "yesterday", isOwn: false, isCompact: false) {
                Text("Rename this.")
            }
        }
    }
    .padding()
    .frame(width: 520)
    .background(Theme.surface)
}
