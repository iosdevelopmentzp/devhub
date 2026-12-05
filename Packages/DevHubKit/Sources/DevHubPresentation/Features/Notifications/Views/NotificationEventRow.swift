import SwiftUI
import DevHubDomain
import DevHubUI

struct NotificationEventRow: View {
    let model: NotificationEventRowModel
    let onOpen: () -> Void

    private static let iconSide: CGFloat = 28
    private static let lineSpacing: CGFloat = 2

    var body: some View {
        RowContainer(verticalPadding: Space.s - 1) { isHovered in
            HStack(alignment: .top, spacing: Space.m) {
                IconTile(systemImage: model.icon, tint: model.iconTint.color, size: Self.iconSide)
                    .hint(model.iconHint)
                VStack(alignment: .leading, spacing: Self.lineSpacing) {
                    Text(model.title)
                        .font(Typo.body.weight(.medium))
                        .lineLimit(2)
                        .copyOnClick(model.title, label: model.title)
                    if model.detail.isEmpty == false {
                        Text(model.detail)
                            .font(Typo.meta)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .copyOnClick(model.detail, label: model.detail)
                    }
                }
                Spacer(minLength: Space.s)
                VStack(alignment: .trailing, spacing: Self.lineSpacing) {
                    Text(model.dateText)
                        .font(Typo.meta)
                        .foregroundStyle(.secondary)
                    if let placeText = model.placeText {
                        Text(placeText)
                            .font(Typo.meta)
                            .foregroundStyle(.tertiary)
                    }
                }
                .fixedSize()
                HoverActions(isVisible: isHovered && model.openHint != nil, count: 1, spacing: 0) {
                    if let openHint = model.openHint {
                        IconButton(systemImage: "arrow.up.right", help: openHint, tint: .secondary, action: onOpen)
                    }
                }
            }
        }
        .contextMenu {
            if let openHint = model.openHint {
                Button(openHint, systemImage: "arrow.up.right") { onOpen() }
            }
        }
    }
}

#Preview {
    NotificationEventRow(model: .preview) {}
        .frame(width: 640)
        .previewEnvironment()
}
