import SwiftUI
import DevHubDomain
import DevHubUI

struct PaletteRow: View {
    let item: PaletteItem
    let words: [String]
    let isHighlighted: Bool
    let onRun: () -> Void

    private static let iconWidth: CGFloat = 18

    var body: some View {
        Button(action: onRun) {
            HStack(spacing: Space.s) {
                Image(systemName: item.systemImage)
                    .font(Typo.label)
                    .foregroundStyle(isHighlighted ? Color.accentColor : Color.secondary)
                    .frame(width: Self.iconWidth)
                Text(title)
                    .font(Typo.body)
                    .lineLimit(1)
                    .layoutPriority(1)
                Text(item.subtitle)
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Spacer(minLength: Space.s)
                Text(item.section)
                    .font(Typo.meta)
                    .foregroundStyle(.tertiary)
                    .fixedSize()
            }
            .padding(.horizontal, Space.s)
            .padding(.vertical, Space.s - 2)
            .background(isHighlighted ? Theme.accentSoft : Color.clear, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
            .padding(.horizontal, Space.s)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var title: AttributedString {
        var text = AttributedString(item.title)
        for range in PaletteHighlight.ranges(of: words, in: item.title) {
            guard let matched = Range(range, in: text) else { continue }
            text[matched].foregroundColor = .accentColor
            text[matched].font = Typo.rowTitle
        }
        return text
    }
}

#Preview {
    VStack(spacing: 0) {
        PaletteRow(item: PaletteItem(id: "tab:git", title: "Git", subtitle: "Show the tab", systemImage: "arrow.triangle.branch", section: "Tabs", command: .showTab(.feature(.git))), words: ["gi"], isHighlighted: true, onRun: {})
        PaletteRow(item: PaletteItem(id: "action:build", title: "Build & Run", subtitle: "Built-in action", systemImage: "bolt", section: "Actions", command: .openSettings), words: ["build"], isHighlighted: false, onRun: {})
    }
    .frame(width: 560)
    .padding(.vertical)
}
