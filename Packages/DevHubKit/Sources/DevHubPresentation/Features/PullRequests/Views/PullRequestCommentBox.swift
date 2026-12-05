import SwiftUI
import DevHubUI

struct PullRequestCommentBox: View {
    let model: PullRequestCommentBoxModel
    let onSave: (String) -> Void
    let onSend: (PullRequestDetailStore.CommentKind, String) -> Void

    @State private var text: String

    init(model: PullRequestCommentBoxModel, onSave: @escaping (String) -> Void, onSend: @escaping (PullRequestDetailStore.CommentKind, String) -> Void) {
        self.model = model
        self.onSave = onSave
        self.onSend = onSend
        _text = State(initialValue: model.draft)
    }

    var body: some View {
        StableHeight {
            box
        }
    }

    private var box: some View {
        VStack(alignment: .trailing, spacing: Space.s - 2) {
            TextField(model.placeholder, text: $text, axis: .vertical)
                .textFieldStyle(.roundedBorder)
                .font(Typo.body)
                .lineLimit(2...8)
                .disabled(model.isBusy)
            HStack(spacing: Space.s) {
                if model.isBusy {
                    ProgressView()
                        .controlSize(.small)
                }
                if model.canRequestChanges {
                    Button("Request Changes", systemImage: "exclamationmark.bubble") {
                        onSend(.requestChanges, text)
                    }
                    .controlSize(.small)
                    .disabled(model.canSend(text) == false)
                    .hint(model.requestChangesHint)
                }
                Button("Comment", systemImage: "text.bubble") {
                    onSend(.comment, text)
                }
                .controlSize(.small)
                .keyboardShortcut(.return, modifiers: .command)
                .disabled(model.canSend(text) == false)
                .hint("Post the comment (⌘Return)")
            }
        }
        .onChange(of: model.draft) { _, draft in
            text = draft
        }
        .onDisappear {
            guard text != model.draft else { return }
            onSave(text)
        }
    }
}

#Preview {
    PullRequestCommentBox(model: .preview, onSave: { _ in }, onSend: { _, _ in })
        .padding()
        .frame(width: 520)
}
