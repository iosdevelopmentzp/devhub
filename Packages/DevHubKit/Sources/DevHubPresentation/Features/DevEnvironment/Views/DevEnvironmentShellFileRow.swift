import SwiftUI
import DevHubDomain
import DevHubUI

struct DevEnvironmentShellFileRow: View {
    let model: DevEnvironmentShellFileModel
    let onOpen: (String) -> Void
    let onCopyPath: (String) -> Void

    @State private var isHovered = false

    private static let lineNumberWidth: CGFloat = 28

    var body: some View {
        HStack(alignment: .top, spacing: Space.s) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: Space.s) {
                    Text(model.path)
                        .font(Typo.mono.weight(.semibold))
                        .foregroundStyle(model.canOpen ? .primary : .secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    if let status = model.status {
                        StatusBadge(model: status)
                    }
                }
                Text(model.timing)
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(model.lines) { line in
                    HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                        Text(line.number)
                            .foregroundStyle(.tertiary)
                            .frame(width: Self.lineNumberWidth, alignment: .trailing)
                        Text(line.text)
                            .lineLimit(2)
                            .truncationMode(.middle)
                            .textSelection(.enabled)
                    }
                    .font(Typo.mono)
                }
                if let empty = model.emptyText {
                    Text(empty)
                        .font(Typo.meta)
                        .foregroundStyle(.tertiary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if model.canOpen {
                HoverActions(isVisible: isHovered, count: 2, spacing: Space.xs) {
                    IconButton(systemImage: "doc.on.doc", help: "Copy the file path", tint: .secondary) { onCopyPath(model.fullPath) }
                    IconButton(systemImage: "square.and.pencil", help: "Open in Editor", tint: .secondary) { onOpen(model.fullPath) }
                }
            }
        }
        .padding(.vertical, Space.xs + 2)
        .contentShape(Rectangle())
        .onHover { isHovered = $0 }
        .contextMenu {
            if model.canOpen {
                Button("Open in Editor") { onOpen(model.fullPath) }
            }
            Button("Copy Path") { onCopyPath(model.fullPath) }
        }
    }
}

#Preview {
    DevEnvironmentShellFileRow(model: .preview, onOpen: { _ in }, onCopyPath: { _ in })
        .padding()
        .frame(width: 600)
}
