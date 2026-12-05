import SwiftUI
import DevHubDomain
import DevHubUI

struct PaletteKeyRow: View {
    var body: some View {
        HStack(spacing: Space.m) {
            key("↩", title: "run")
            key("↑↓", title: "move")
            key("esc", title: "close")
            Spacer(minLength: Space.s)
            key("⌘1–9", title: "tabs")
        }
        .padding(.horizontal, Space.m)
        .padding(.vertical, Space.s)
        .frame(maxWidth: .infinity)
        .background(Theme.base)
    }

    private func key(_ cap: String, title: String) -> some View {
        HStack(spacing: Space.xs) {
            KeyCap(cap)
            Text(title)
                .font(Typo.meta)
                .foregroundStyle(.secondary)
        }
        .fixedSize()
    }
}

#Preview {
    PaletteKeyRow()
        .frame(width: 560)
}
