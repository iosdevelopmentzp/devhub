import SwiftUI
import DevHubDomain
import DevHubUI

struct NetworkRequestRow: View {
    let model: NetworkRequestRowModel
    let onToggle: () -> Void

    static let methodWidth: CGFloat = 56
    private static let statusWidth: CGFloat = 56
    private static let durationWidth: CGFloat = 64
    private static let timeWidth: CGFloat = 88

    var body: some View {
        RowContainer(verticalPadding: 7, isHighlighted: model.isSelected) { isHovered in
            HStack(spacing: Space.s) {
                Tag(model.method, tint: model.methodTint.color)
                    .frame(width: Self.methodWidth, alignment: .leading)
                pathAndHost
                    .frame(maxWidth: .infinity, alignment: .leading)
                Tag(model.status, tint: model.statusTint.color)
                    .hint(model.statusHint)
                    .frame(width: Self.statusWidth, alignment: .trailing)
                Text(model.duration)
                    .font(Typo.mono)
                    .foregroundStyle(model.durationTint.color)
                    .lineLimit(1)
                    .frame(width: Self.durationWidth, alignment: .trailing)
                Text(model.time)
                    .font(Typo.mono)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .frame(width: Self.timeWidth, alignment: .trailing)
                Image(systemName: model.isSelected ? "chevron.up" : "chevron.down")
                    .font(Typo.micro)
                    .foregroundStyle(.secondary)
                    .opacity(isHovered || model.isSelected ? 1 : 0)
            }
        }
        .onTapGesture(perform: onToggle)
    }

    private var pathAndHost: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: Space.xs + 2) {
                if let operationTag = model.operationTag {
                    ModelTag(model: operationTag)
                }
                Text(model.path)
                    .font(Typo.mono.weight(.medium))
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .hintWhenTruncated(model.path)
            }
            HStack(spacing: Space.xs + 2) {
                Text(model.host)
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
                ForEach(model.tags, id: \.self) { tag in
                    ModelTag(model: tag, isPlain: true)
                }
                ForEach(model.attentionTags, id: \.self) { tag in
                    ModelTag(model: tag)
                }
            }
        }
    }
}

#Preview {
    NetworkRequestRow(model: .preview, onToggle: {})
        .previewEnvironment()
        .frame(width: 720)
}
