import SwiftUI

package struct CommandField: View {
    private let prompt: String
    private let shortcut: String
    private let action: () -> Void

    @State private var isHovered = false

    private static let height: CGFloat = 26
    private static let minimumWidth: CGFloat = 150
    private static let maximumWidth: CGFloat = 240

    package init(prompt: String, shortcut: String, action: @escaping () -> Void) {
        self.prompt = prompt
        self.shortcut = shortcut
        self.action = action
    }

    package var body: some View {
        Button(action: action) {
            HStack(spacing: Space.s - 2) {
                Image(systemName: "magnifyingglass")
                    .font(Typo.meta.weight(.medium))
                Text(prompt)
                    .lineLimit(1)
                Spacer(minLength: Space.s)
                KeyCap(shortcut)
            }
            .font(Typo.label)
            .foregroundStyle(.secondary)
            .padding(.horizontal, Space.s)
            .frame(height: Self.height)
            .frame(minWidth: Self.minimumWidth, maxWidth: Self.maximumWidth)
            .background(isHovered ? Theme.surface : Theme.subtle, in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Radius.control, style: .continuous)
                    .strokeBorder(Theme.border)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }
}

#Preview {
    CommandField(prompt: "Search or run…", shortcut: "⌘K") {}
        .padding()
        .background(Theme.base)
}
