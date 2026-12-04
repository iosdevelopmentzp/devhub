import SwiftUI

package struct SelectionBox: View {
    package let state: SelectionBoxState
    package let help: String
    package let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    package init(state: SelectionBoxState, help: String, action: @escaping () -> Void) {
        self.state = state
        self.help = help
        self.action = action
    }

    package var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 15, weight: .regular))
                .foregroundStyle(state == .off ? Color.secondary : Color.accentColor)
                .opacity(isEnabled ? 1 : 0.35)
                .frame(width: IconButton.side, height: IconButton.side)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .hint(help)
    }

    private var systemImage: String {
        switch state {
        case .off: "square"
        case .on: "checkmark.square.fill"
        case .mixed: "minus.square.fill"
        }
    }
}

#Preview {
    HStack {
        SelectionBox(state: .off, help: "Select", action: {})
        SelectionBox(state: .on, help: "Deselect", action: {})
        SelectionBox(state: .mixed, help: "Select all", action: {})
        SelectionBox(state: .off, help: "In use", action: {})
            .disabled(true)
    }
    .padding()
}
