import SwiftUI
import DevHubDomain
import DevHubUI

struct UtilsTabButton: View {
    let item: TabItem
    let isSelected: Bool
    let hint: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Space.xs + 1) {
                Image(systemName: item.systemImage)
                    .font(Typo.meta.weight(.medium))
                Text(item.title)
                    .font(Typo.label.weight(isSelected ? .semibold : .medium))
                    .lineLimit(1)
            }
            .foregroundStyle(isSelected ? Color.accentColor : .secondary)
            .fixedSize()
            .padding(.vertical, Space.s)
            .overlay(alignment: .bottom) {
                Capsule()
                    .fill(isSelected ? Color.accentColor : Color.clear)
                    .frame(height: 2)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .hint(hint)
    }
}

#Preview {
    HStack(spacing: Space.l) {
        UtilsTabButton(item: TabItem(id: .utility(.tickets), title: "Tickets", systemImage: "ticket", searchPrompt: "Filter tickets"), isSelected: true, hint: "Tickets") {}
        UtilsTabButton(item: TabItem(id: .utility(.disk), title: "Disk", systemImage: "internaldrive", searchPrompt: "Filter folders"), isSelected: false, hint: "Disk") {}
    }
    .padding()
    .previewEnvironment()
}
