import SwiftUI
import DevHubDomain
import DevHubUI

struct TicketCommentsCard: View {
    let comments: [TicketCommentModel]
    let recentComments: [TicketCommentModel]
    let earlierCommentsTitle: String?
    let isBusy: Bool
    @Binding var isComposing: Bool
    let onSend: (String) async -> Bool

    @State private var draft = ""
    @State private var showsAllComments = false
    @FocusState private var isDraftFocused: Bool

    var body: some View {
        SectionCard("Comments", systemImage: "text.bubble", count: comments.isEmpty ? nil : "\(comments.count)", isExpanded: nil) {
            VStack(alignment: .leading, spacing: Space.l) {
                if let earlierCommentsTitle, showsAllComments == false {
                    Button(earlierCommentsTitle) { showsAllComments = true }
                        .buttonStyle(LinkButtonStyle(.accent))
                        .fixedSize()
                }
                if comments.isEmpty && isComposing == false {
                    Text("No comments yet")
                        .font(Typo.meta)
                        .foregroundStyle(.secondary)
                }
                ForEach(showsAllComments ? comments : recentComments) { comment in
                    CommentBubble(author: comment.author, time: comment.dateText, isOwn: false, isCompact: false) {
                        ExpandableText(AttributedString(comment.body), lineLimit: 8)
                    }
                }
                if isComposing {
                    composer
                }
            }
        }
        .animation(Motion.fold, value: isComposing)
        .animation(Motion.fold, value: showsAllComments)
        .onChange(of: isComposing) { _, isOn in
            guard isOn else { return }
            isDraftFocused = true
        }
    }

    private var composer: some View {
        VStack(alignment: .leading, spacing: Space.s - 2) {
            TextField("Write a comment", text: $draft, axis: .vertical)
                .textFieldStyle(.roundedBorder)
                .lineLimit(2...6)
                .focused($isDraftFocused)
                .disabled(isBusy)
            HStack(spacing: Space.s) {
                Button("Send") { send() }
                    .keyboardShortcut(.return, modifiers: .command)
                    .disabled(isBusy || draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .fixedSize()
                Button("Cancel") {
                    isComposing = false
                    draft = ""
                }
                .keyboardShortcut(.cancelAction)
                .disabled(isBusy)
                .fixedSize()
                if isBusy {
                    ProgressView()
                        .controlSize(.small)
                }
                Text("⌘↩ sends, Esc cancels")
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
            }
            .controlSize(.small)
        }
        .id(TicketDetailsPage.composerID)
    }

    private func send() {
        let text = draft
        Task {
            guard await onSend(text) else { return }
            draft = ""
            isComposing = false
        }
    }
}

#Preview {
    @Previewable @State var isComposing = true
    TicketCommentsCard(
        comments: [.preview],
        recentComments: [.preview],
        earlierCommentsTitle: nil,
        isBusy: false,
        isComposing: $isComposing,
        onSend: { _ in true }
    )
    .padding()
    .frame(width: 640)
    .previewEnvironment()
}
