import SwiftUI
import DevHubDomain
import DevHubUI

struct DiskCleanupGroupHeader: View {
    let model: DiskCleanupGroupModel
    let isExpanded: Bool
    let onSelect: () -> Void
    let onToggleExpanded: () -> Void

    var body: some View {
        RowContainer(verticalPadding: 7) { _ in
            HStack(alignment: .center, spacing: 10) {
                SelectionBox(state: model.selection, help: model.selectHint, action: onSelect)
                    .disabled(model.canSelect == false)
                IconTile(systemImage: model.icon, tint: model.iconTint.color, size: 28)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(model.title)
                            .font(.callout.weight(.medium))
                            .lineLimit(1)
                        ForEach(model.tags, id: \.self) { ModelTag(model: $0) }
                    }
                    Text(model.summary)
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .rotationEffect(.degrees(isExpanded ? 90 : 0))
                    .frame(width: IconButton.side, height: IconButton.side)
                    .hint(isExpanded ? "Hide the lines" : "Show one line each")
            }
        }
        .onTapGesture(perform: onToggleExpanded)
    }
}

#Preview {
    DiskCleanupGroupHeader(model: .preview, isExpanded: false, onSelect: {}, onToggleExpanded: {})
        .previewEnvironment()
}
