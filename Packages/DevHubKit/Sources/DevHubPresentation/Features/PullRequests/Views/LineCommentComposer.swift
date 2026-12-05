import SwiftUI
import DevHubUI

struct LineCommentComposer: View {
    let model: LineComposerModel
    let onSave: (String) -> Void
    let onSend: (String) -> Void
    let onCancel: () -> Void

    @State private var text: String

    init(model: LineComposerModel, onSave: @escaping (String) -> Void, onSend: @escaping (String) -> Void, onCancel: @escaping () -> Void) {
        self.model = model
        self.onSave = onSave
        self.onSend = onSend
        self.onCancel = onCancel
        _text = State(initialValue: model.text)
    }

    var body: some View {
        StableHeight {
            composer
        }
    }

    private var composer: some View {
        VStack(alignment: .trailing, spacing: 6) {
            TextField(model.placeholder, text: $text, axis: .vertical)
                .textFieldStyle(.roundedBorder)
                .font(.caption)
                .lineLimit(2...8)
                .disabled(model.isBusy)
            HStack(spacing: 8) {
                if model.isBusy {
                    ProgressView()
                        .controlSize(.small)
                }
                Button("Cancel", action: onCancel)
                    .controlSize(.small)
                    .keyboardShortcut(.cancelAction)
                    .disabled(model.isBusy)
                Button("Comment", systemImage: "plus.bubble") {
                    onSend(text)
                }
                .controlSize(.small)
                .keyboardShortcut(.return, modifiers: .command)
                .disabled(model.canSend(text) == false)
                .hint("Start a review thread on this line (⌘Return)")
            }
        }
        .padding(8)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).strokeBorder(Color.accentColor.opacity(0.5)))
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .onChange(of: model.text) { _, saved in
            text = saved
        }
        .onDisappear {
            guard text != model.text else { return }
            onSave(text)
        }
    }
}

#Preview {
    LineCommentComposer(model: .preview, onSave: { _ in }, onSend: { _ in }, onCancel: {})
        .padding()
        .frame(width: 520)
}
