import SwiftUI
import DevHubDomain
import DevHubUI

struct UtilsTabBar: View {
    @Environment(Navigator.self) private var navigator

    let items: [TabItem]
    let selection: TabID?
    let onSelect: (TabID) -> Void

    static let moveHint = "Drag to change the order. Right-click to show it in the tab bar."

    var body: some View {
        ViewThatFits(in: .horizontal) {
            tabs
            ScrollView(.horizontal, showsIndicators: false) {
                tabs
            }
        }
        .padding(.horizontal, Space.gutter)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.base)
    }

    private var tabs: some View {
        HStack(spacing: Space.l) {
            ForEach(items) { item in
                UtilsTabButton(item: item, isSelected: item.id == selection, hint: hint(for: item)) {
                    onSelect(item.id)
                }
                .tabReordering(item.id, navigator: navigator)
                .tabPlacementMenu(for: item.id, isEnabled: navigator.canMove(item.id) || navigator.layout.hasCustomOrder)
            }
        }
        .padding(.top, Space.xs)
    }

    private func hint(for item: TabItem) -> String {
        guard navigator.canMove(item.id) else { return item.title }
        return "\(item.title). \(Self.moveHint)"
    }
}

#Preview {
    UtilsTabBar(
        items: [TabItem(id: .utility(.compressVideo), title: "Compress Video", systemImage: "film", searchPrompt: "Filter videos"), TabItem(id: .custom("qa"), title: "QA", systemImage: "wrench", searchPrompt: "Search QA")],
        selection: .utility(.compressVideo)
    ) { _ in }
    .previewEnvironment()
}
