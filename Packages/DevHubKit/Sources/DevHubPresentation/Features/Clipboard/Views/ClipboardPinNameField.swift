import SwiftUI
import DevHubDomain
import DevHubUI

struct ClipboardPinNameField: View {
    @Binding var name: String
    let onCancel: () -> Void
    let onPin: () -> Void

    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: Space.s) {
            Image(systemName: "pin")
                .font(Typo.meta)
                .foregroundStyle(.secondary)
            TextField("Name (optional)", text: $name)
                .textFieldStyle(.roundedBorder)
                .font(Typo.label)
                .focused($isFocused)
                .onSubmit(onPin)
                .onExitCommand(perform: onCancel)
            Button("Cancel", action: onCancel)
                .fixedSize()
            Button("Pin", action: onPin)
                .keyboardShortcut(.defaultAction)
                .fixedSize()
        }
        .controlSize(.small)
        .padding(Space.s)
        .background(Theme.accentSoft, in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
        .onAppear { isFocused = true }
    }
}

#Preview {
    @Previewable @State var name = "Status check"
    ClipboardPinNameField(name: $name, onCancel: {}, onPin: {})
        .padding()
        .frame(width: 480)
}
