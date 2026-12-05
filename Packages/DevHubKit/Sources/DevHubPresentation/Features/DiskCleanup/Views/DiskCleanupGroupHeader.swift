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
            HStack(alignment: .center, spacing: Space.s + 2) {
                SelectionBox(state: model.selection, help: model.selectHint, action: onSelect)
                    .disabled(model.canSelect == false)
                IconTile(systemImage: model.icon, tint: model.iconTint.color, size: 28)
                VStack(alignment: .leading, spacing: Space.xs / 2) {
                    HStack(spacing: Space.s - 2) {
                        Text(model.title)
                            .font(Typo.rowTitle)
                            .lineLimit(1)
                        ForEach(model.tags, id: \.self) { ModelTag(model: $0) }
                    }
                    Text(model.summary)
                        .font(Typo.meta.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: Space.s)
                Image(systemName: "chevron.right")
                    .font(Typo.micro)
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
