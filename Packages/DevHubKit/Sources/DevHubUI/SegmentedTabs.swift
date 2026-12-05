import SwiftUI

package struct SegmentedTabs<ID: Hashable>: View {
    @Binding private var selection: ID
    private let items: [SegmentedTabItem<ID>]
    private let style: SegmentedTabsStyle

    package init(selection: Binding<ID>, items: [SegmentedTabItem<ID>], style: SegmentedTabsStyle) {
        self._selection = selection
        self.items = items
        self.style = style
    }

    package var body: some View {
        ViewThatFits(in: .horizontal) {
            row
            ScrollView(.horizontal, showsIndicators: false) {
                row
            }
        }
    }

    @ViewBuilder
    private var row: some View {
        switch style {
        case .underline:
            HStack(spacing: Space.l) {
                ForEach(items) { item in
                    underlineButton(item)
                }
            }
        case .track:
            HStack(spacing: 2) {
                ForEach(items) { item in
                    trackButton(item)
                }
            }
            .padding(2)
            .background(Theme.divider, in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
        }
    }

    private func underlineButton(_ item: SegmentedTabItem<ID>) -> some View {
        let isSelected = item.id == selection
        return Button {
            selection = item.id
        } label: {
            label(item, isSelected: isSelected)
                .padding(.vertical, Space.s - 2)
                .overlay(alignment: .bottom) {
                    Capsule()
                        .fill(isSelected ? Color.accentColor : Color.clear)
                        .frame(height: 2)
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func trackButton(_ item: SegmentedTabItem<ID>) -> some View {
        let isSelected = item.id == selection
        return Button {
            selection = item.id
        } label: {
            label(item, isSelected: isSelected)
                .padding(.horizontal, Space.m - 2)
                .frame(minHeight: 22)
                .background {
                    if isSelected {
                        RoundedRectangle(cornerRadius: Radius.control - 2, style: .continuous)
                            .fill(Theme.surface)
                            .shadow(color: Theme.shadow, radius: 1, y: 0.5)
                    }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func label(_ item: SegmentedTabItem<ID>, isSelected: Bool) -> some View {
        HStack(spacing: Space.xs + 1) {
            if let systemImage = item.systemImage {
                Image(systemName: systemImage)
                    .font(Typo.meta.weight(.medium))
            }
            Text(item.title)
                .font(Typo.label.weight(isSelected ? .semibold : .medium))
                .lineLimit(1)
            if let badge = item.badge {
                CountBadge(badge)
            }
        }
        .foregroundStyle(foreground(isSelected: isSelected))
        .fixedSize()
    }

    private func foreground(isSelected: Bool) -> Color {
        guard isSelected else { return .secondary }
        return style == .underline ? .accentColor : .primary
    }
}

#Preview {
    @Previewable @State var tool = "tickets"
    @Previewable @State var scope = "mine"
    VStack(alignment: .leading, spacing: Space.l) {
        SegmentedTabs(
            selection: $tool,
            items: [
                SegmentedTabItem(id: "tickets", title: "Tickets", systemImage: "ticket"),
                SegmentedTabItem(id: "video", title: "Compress Video", systemImage: "film"),
                SegmentedTabItem(id: "disk", title: "Disk", systemImage: "internaldrive", badge: "3")
            ],
            style: .underline
        )
        SegmentedTabs(
            selection: $scope,
            items: [
                SegmentedTabItem(id: "mine", title: "Mine", badge: "4"),
                SegmentedTabItem(id: "review", title: "To review", badge: "2"),
                SegmentedTabItem(id: "all", title: "All")
            ],
            style: .track
        )
        SegmentedTabs(
            selection: $tool,
            items: ["Local", "Remote", "History", "Reflog", "Changes", "Hidden", "Stash"].map { SegmentedTabItem(id: $0, title: $0, badge: "2") },
            style: .underline
        )
        .frame(width: 260)
    }
    .padding()
    .frame(width: 480)
    .background(Theme.base)
}
