import SwiftUI
import DevHubDomain
import DevHubUI

struct FeatureTabBar: View {
    @Environment(Navigator.self) private var navigator
    @Environment(ConfigStore.self) private var config
    @Environment(\.codeHostWords) private var words

    @Binding var selection: TabID

    @Namespace private var titledPlate
    @Namespace private var iconPlate

    static let moveHint = "Drag to change the order. Right-click to move it to Utils."
    static let orderHint = "Drag to change the order."

    var body: some View {
        ViewThatFits(in: .horizontal) {
            tabs(showsTitles: true, plate: titledPlate)
            tabs(showsTitles: false, plate: iconPlate)
        }
        .padding(.horizontal, Space.s)
        .padding(.vertical, Space.xs)
        .animation(Motion.fast, value: selection)
    }

    private var items: [TabItem] {
        TabItemMapper.items(in: .bar, layout: navigator.layout, customTabs: config.resolved.tabs, words: words)
    }

    private func tabs(showsTitles: Bool, plate: Namespace.ID) -> some View {
        FeatureTabStripLayout(spacing: Space.xs) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                FeatureTabButton(
                    item: item,
                    isSelected: item.id == selection,
                    shortcutIndex: index + 1,
                    showsTitle: showsTitles,
                    hintDetail: navigator.canMove(item.id) ? Self.moveHint : Self.orderHint,
                    plate: plate
                ) {
                    selection = item.id
                }
                .tabReordering(item.id, navigator: navigator)
                .tabPlacementMenu(for: item.id, isEnabled: navigator.canMove(item.id) || navigator.layout.hasCustomOrder)
            }
        }
    }
}

#Preview {
    @Previewable @State var selection = TabID.feature(.git)
    VStack(spacing: 0) {
        FeatureTabBar(selection: $selection)
        Divider()
        Spacer()
    }
    .previewEnvironment()
}
