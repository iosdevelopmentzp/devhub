import SwiftUI
import DevHubDomain
import DevHubUI

struct SettingsAnchorChip: View {
    let title: String
    let systemImage: String
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: Space.xs + 1) {
                Image(systemName: systemImage)
                    .font(Typo.meta.weight(.medium))
                Text(title)
                    .font(Typo.label.weight(.medium))
                    .lineLimit(1)
            }
            .foregroundStyle(isHovered ? Color.primary : .secondary)
            .fixedSize()
            .padding(.horizontal, Space.s + 2)
            .padding(.vertical, Space.xs + 1)
            .background(isHovered ? Theme.hover : Theme.subtle, in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .hint("Scroll to \(title)")
    }
}

#Preview {
    HStack {
        SettingsAnchorChip(title: "General", systemImage: "gearshape") {}
        SettingsAnchorChip(title: "Doctor", systemImage: "stethoscope") {}
    }
    .padding()
}
