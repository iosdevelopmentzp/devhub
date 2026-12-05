import SwiftUI
import DevHubDomain
import DevHubUI

struct DevEnvironmentToolRow: View {
    let model: DevEnvironmentToolRowModel
    let onCopyPath: (String) -> Void
    let onReveal: (String) -> Void

    @State private var isHovered = false

    var body: some View {
        HStack(alignment: .top, spacing: Space.s) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: Space.s) {
                    Text(model.name)
                        .font(Typo.mono.weight(.semibold))
                        .lineLimit(1)
                        .fixedSize()
                    Text(model.version)
                        .font(Typo.meta)
                        .foregroundStyle(model.isMissing ? .tertiary : .secondary)
                        .lineLimit(1)
                        .fixedSize()
                    if let origin = model.origin {
                        StatusBadge(model: origin)
                    }
                }
                if let path = model.path {
                    Text(path)
                        .font(Typo.mono)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .hintWhenTruncated(path)
                }
                ForEach(model.notes, id: \.self) { note in
                    Text(note)
                        .font(Typo.meta)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let fullPath = model.fullPath {
                HoverActions(isVisible: isHovered, count: 2, spacing: Space.xs) {
                    IconButton(systemImage: "doc.on.doc", help: "Copy the path", tint: .secondary) { onCopyPath(fullPath) }
                    IconButton(systemImage: "folder", help: "Show in Finder", tint: .secondary) { onReveal(fullPath) }
                }
            }
        }
        .padding(.vertical, 7)
        .contentShape(Rectangle())
        .onHover { isHovered = $0 }
        .contextMenu {
            if let fullPath = model.fullPath {
                Button("Copy Path") { onCopyPath(fullPath) }
                Button("Show in Finder") { onReveal(fullPath) }
            }
        }
    }
}

#Preview {
    DevEnvironmentToolRow(model: .preview, onCopyPath: { _ in }, onReveal: { _ in })
        .frame(width: 600)
}
