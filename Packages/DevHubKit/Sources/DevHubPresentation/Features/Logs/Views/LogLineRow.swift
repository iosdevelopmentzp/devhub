import SwiftUI
import DevHubDomain
import DevHubUI

struct LogLineRow: View {
    let model: LogLineRowModel

    private static let levelDotSide: CGFloat = 6
    private static let categoryMaxWidth: CGFloat = 140

    var body: some View {
        RowContainer(verticalPadding: 2) { _ in
            HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                Text(model.timestamp)
                    .font(Typo.mono)
                    .foregroundStyle(.secondary)
                    .fixedSize()
                Circle()
                    .fill(model.levelTint.color.opacity(model.levelOpacity))
                    .frame(width: Self.levelDotSide, height: Self.levelDotSide)
                    .hint(model.levelTitle)
                if let category = model.category {
                    Text(category)
                        .font(Typo.meta)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .frame(maxWidth: Self.categoryMaxWidth, alignment: .leading)
                        .hintWhenTruncated(category)
                }
                Text(model.message)
                    .font(Typo.mono)
                    .foregroundStyle(model.messageTint?.color ?? Color.primary.opacity(0.85))
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .copyOnClick(model.message, label: "log line")
            }
        }
    }
}

#Preview {
    LogLineRow(model: .preview)
        .previewEnvironment()
}
