import SwiftUI
import DevHubDomain
import DevHubUI

struct DevEnvironmentPathRow: View {
    let model: DevEnvironmentPathRowModel
    let onCopyPath: (String) -> Void
    let onReveal: (String) -> Void

    @State private var isHovered = false

    private static let numberWidth: CGFloat = 22

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s) {
            Text(model.number)
                .font(Typo.mono)
                .foregroundStyle(.tertiary)
                .frame(width: Self.numberWidth, alignment: .trailing)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: Space.s) {
                    Text(model.path)
                        .font(Typo.mono)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .hintWhenTruncated(model.fullPath)
                    StatusBadge(model: model.status)
                }
                let details = [model.commands, model.source].compactMap(\.self)
                if details.isEmpty == false {
                    Text(details.joined(separator: " · "))
                        .font(Typo.meta)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            HoverActions(isVisible: isHovered, count: 2, spacing: Space.xs) {
                IconButton(systemImage: "doc.on.doc", help: "Copy the folder path", tint: .secondary) { onCopyPath(model.fullPath) }
                IconButton(systemImage: "folder", help: "Open in Finder", tint: .secondary) { onReveal(model.fullPath) }
            }
        }
        .padding(.vertical, Space.xs + 2)
        .contentShape(Rectangle())
        .onHover { isHovered = $0 }
        .contextMenu {
            Button("Copy Path") { onCopyPath(model.fullPath) }
            Button("Open in Finder") { onReveal(model.fullPath) }
        }
    }
}

#Preview {
    DevEnvironmentPathRow(model: .preview, onCopyPath: { _ in }, onReveal: { _ in })
        .padding()
        .frame(width: 600)
}
