import SwiftUI
import DevHubDomain
import DevHubUI

struct ActivityRow: View {
    let model: ActivityRowModel
    let onOpen: () -> Void

    var body: some View {
        RowContainer(verticalPadding: Space.s) { _ in
            HStack(alignment: .top, spacing: Space.s) {
                StatusDot(color: model.dotTint.color.opacity(model.dotOpacity))
                    .padding(.top, Space.xs + 1)
                VStack(alignment: .leading, spacing: Space.xs / 2) {
                    Text(model.title)
                        .font(Typo.body)
                        .lineLimit(1)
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
                VStack(alignment: .trailing, spacing: Space.xs / 2) {
                    Text(model.dateText)
                        .font(Typo.meta)
                        .foregroundStyle(.secondary)
                    if let kindTitle = model.kindTitle {
                        Text(kindTitle)
                            .font(Typo.meta)
                            .foregroundStyle(.tertiary)
                    }
                }
                .fixedSize()
                if let openHint = model.openHint {
                    IconButton(systemImage: "arrow.up.right", help: openHint, tint: .secondary) {
                        onOpen()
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
    ActivityRow(model: .preview) {}
        .previewEnvironment()
}
