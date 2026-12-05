import AppKit
import SwiftUI
import DevHubDomain
import DevHubUI

struct ClipboardRow: View {
    let model: ClipboardRowModel
    let isNaming: Bool
    @Binding var name: String
    let isConfirmingDelete: Bool
    let cachedThumbnail: NSImage?
    let loadThumbnail: (ClipboardItem.ID) async -> NSImage?
    let onCopy: () -> Void
    let onPin: () -> Void
    let onRename: () -> Void
    let onConfirmPin: () -> Void
    let onCancel: () -> Void
    let onDelete: () -> Void
    let onConfirmDelete: () -> Void

    var body: some View {
        RowContainer(verticalPadding: 7) { isHovered in
            VStack(alignment: .leading, spacing: Space.s) {
                HStack(alignment: .center, spacing: Space.s + 2) {
                    leading
                    content
                    Spacer(minLength: Space.s)
                    HoverActions(isVisible: isHovered && isNaming == false && isConfirmingDelete == false, count: 3, spacing: 2) {
                        IconButton(systemImage: "doc.on.doc", help: "Copy", action: onCopy)
                        IconButton(systemImage: model.pinIcon, help: model.pinTitle, action: onPin)
                        IconButton(systemImage: "trash", help: "Delete", tint: .red, action: onDelete)
                    }
                }
                if isNaming {
                    ClipboardPinNameField(name: $name, onCancel: onCancel, onPin: onConfirmPin)
                }
                if isConfirmingDelete {
                    InlineConfirmation(
                        ClipboardText.deleteTitle(name: model.name),
                        confirmTitle: "Delete",
                        confirmRole: .destructive,
                        onCancel: onCancel,
                        onConfirm: onConfirmDelete
                    )
                }
            }
        }
        .onTapGesture {
            guard isNaming == false else { return }
            onCopy()
        }
        .contextMenu {
            Button("Copy", systemImage: "doc.on.doc", action: onCopy)
            Button(model.pinTitle, systemImage: model.pinIcon, action: onPin)
            if model.isPinned {
                Button("Rename…", systemImage: "pencil", action: onRename)
            }
            Divider()
            Button("Delete", systemImage: "trash", role: .destructive, action: onDelete)
        }
    }

    @ViewBuilder
    private var leading: some View {
        switch model.kind {
        case .image:
            ClipboardThumbnailView(id: model.id, cached: cachedThumbnail, load: loadThumbnail)
        case .text:
            IconTile(systemImage: model.isPinned ? "pin.fill" : "text.alignleft", tint: model.isPinned ? .orange : .secondary, size: 28)
        }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: Space.xs / 2) {
            if let name = model.name {
                Text(name)
                    .font(Typo.rowTitle)
                    .lineLimit(1)
                    .hintWhenTruncated(name)
            }
            if let imageText = model.imageText {
                Text(imageText)
                    .font(model.name == nil ? Typo.rowTitle : Typo.label)
                    .monospacedDigit()
                    .lineLimit(1)
            } else {
                Text(model.preview)
                    .font(Typo.mono)
                    .lineLimit(2)
                    .truncationMode(.tail)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            meta
        }
    }

    private var meta: some View {
        HStack(spacing: Space.xs) {
            if let source = model.source {
                Text(source)
                Text("·")
            }
            Text(model.copiedAt, format: .dateTime.hour().minute())
            if model.kind == .text {
                Text("·")
                Text(model.sizeText)
            }
        }
        .font(Typo.meta)
        .foregroundStyle(.secondary)
        .lineLimit(1)
    }
}

#Preview {
    @Previewable @State var name = ""
    VStack(spacing: 0) {
        ClipboardRow(model: .preview, isNaming: false, name: $name, isConfirmingDelete: false, cachedThumbnail: nil, loadThumbnail: { _ in nil }, onCopy: {}, onPin: {}, onRename: {}, onConfirmPin: {}, onCancel: {}, onDelete: {}, onConfirmDelete: {})
        Divider()
        ClipboardRow(model: .imagePreview, isNaming: false, name: $name, isConfirmingDelete: true, cachedThumbnail: nil, loadThumbnail: { _ in nil }, onCopy: {}, onPin: {}, onRename: {}, onConfirmPin: {}, onCancel: {}, onDelete: {}, onConfirmDelete: {})
    }
    .frame(width: 640)
    .previewEnvironment()
}
