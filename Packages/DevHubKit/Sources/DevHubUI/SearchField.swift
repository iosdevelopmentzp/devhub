import SwiftUI

package struct SearchField: View {
    package let prompt: String
    @Binding package var text: String
    package var focus: FocusState<Bool>.Binding?
    package var onExit: (() -> Void)?

    package static let height: CGFloat = 28

    package init(prompt: String, text: Binding<String>, focus: FocusState<Bool>.Binding? = nil, onExit: (() -> Void)? = nil) {
        self.prompt = prompt
        self._text = text
        self.focus = focus
        self.onExit = onExit
    }

    package var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            field
                .textFieldStyle(.plain)
                .onExitCommand(perform: onExit ?? { text = "" })
            if text.isEmpty == false {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .font(Typo.label)
        .padding(.horizontal, Space.s)
        .frame(height: Self.height)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
                .strokeBorder(Theme.border)
        )
    }

    @ViewBuilder
    private var field: some View {
        if let focus {
            TextField(prompt, text: $text)
                .focused(focus)
        } else {
            TextField(prompt, text: $text)
        }
    }
}

#Preview {
    @Previewable @State var text = ""
    @Previewable @State var filled = "ABC-123"
    VStack(spacing: Space.m) {
        SearchField(prompt: "Filter worktrees", text: $text)
        SearchField(prompt: "Filter worktrees", text: $filled)
    }
    .frame(width: 220)
    .padding()
    .background(Theme.base)
}
