import SwiftUI
import DevHubUI

struct TodayCard: View {
    @Environment(\.isPinnedWindow) private var isPinnedWindow

    let items: [TodayItemModel]
    let onOpen: (TodayTarget) -> Void

    @State private var showsAll = false

    private static let rowHeight: CGFloat = 36

    var body: some View {
        let list = TodayCardMapper.list(items, isWindow: isPinnedWindow, showsAll: showsAll)
        VStack(alignment: .leading, spacing: Space.s) {
            SectionHeader("Today", count: items.isEmpty ? nil : "\(items.count)") {
                if let toggleTitle = list.toggleTitle {
                    Button(toggleTitle) {
                        showsAll.toggle()
                    }
                    .buttonStyle(LinkButtonStyle(.accent))
                }
            }
            if items.isEmpty {
                PanelCard {
                    Label(TodayCardMapper.emptyTitle, systemImage: "checkmark.circle")
                        .font(Typo.meta)
                        .foregroundStyle(.secondary)
                }
            } else {
                VStack(spacing: 0) {
                    ForEach(list.rows) { item in
                        row(item)
                        if item.id != list.rows.last?.id {
                            Divider()
                                .padding(.leading, Space.gutter + Space.l + Space.s)
                        }
                    }
                }
                .padding(.vertical, Space.xs)
                .background(CardBackground())
            }
        }
    }

    private func row(_ item: TodayItemModel) -> some View {
        Button {
            onOpen(item.target)
        } label: {
            RowContainer(verticalPadding: 0) { _ in
                HStack(spacing: Space.s) {
                    Image(systemName: item.icon)
                        .font(Typo.label)
                        .foregroundStyle(item.tint.color)
                        .frame(width: Space.l)
                    Text(item.title)
                        .font(Typo.rowTitle)
                        .lineLimit(1)
                        .hintWhenTruncated(item.title)
                        .layoutPriority(1)
                    Spacer(minLength: Space.s)
                    if let detail = item.detail {
                        Text(detail)
                            .font(Typo.meta)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .hintWhenTruncated(detail)
                    }
                    Image(systemName: "chevron.right")
                        .font(Typo.micro)
                        .foregroundStyle(.tertiary)
                }
                .frame(height: Self.rowHeight)
            }
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    TodayCard(items: [.preview], onOpen: { _ in })
        .padding()
        .frame(width: 520)
}
