import SwiftUI
import DevHubDomain
import DevHubUI

struct DiskCleanupRow: View {
    let model: DiskCleanupRowModel
    let isNested: Bool
    let isConfirming: Bool
    let onToggle: () -> Void
    let onReveal: (String) -> Void
    let onCopyPath: (String) -> Void
    let onRequestDelete: () -> Void
    let onCancel: () -> Void
    let onConfirm: () -> Void

    private static let sizeColumnWidth: CGFloat = 72

    var body: some View {
        RowContainer(verticalPadding: 7, isHighlighted: model.selection == .on) { isHovered in
            VStack(alignment: .leading, spacing: Space.s) {
                HStack(alignment: .center, spacing: Space.s + 2) {
                    SelectionBox(state: model.selection, help: model.selectHint, action: onToggle)
                        .disabled(model.canSelect == false)
                    IconTile(systemImage: model.icon, tint: model.iconTint.color, size: 28)
                    VStack(alignment: .leading, spacing: Space.xs / 2) {
                        HStack(spacing: Space.s - 2) {
                            Text(model.title)
                                .font(Typo.rowTitle)
                                .lineLimit(1)
                                .truncationMode(.middle)
                                .hintWhenTruncated(model.title)
                            ForEach(model.tags, id: \.self) { ModelTag(model: $0) }
                        }
                        Text(model.detail)
                            .font(Typo.meta)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .hintWhenTruncated(model.detail)
                    }
                    Spacer(minLength: Space.s)
                    HoverActions(isVisible: isHovered && isConfirming == false, count: 2, spacing: 2) {
                        if let path = model.path {
                            IconButton(systemImage: "folder", help: "Reveal in Finder") { onReveal(path) }
                        }
                        IconButton(systemImage: model.deleteIcon, help: model.deleteHint, tint: .red, action: onRequestDelete)
                            .disabled(model.canDelete == false)
                    }
                    size
                }
                if isConfirming {
                    InlineConfirmation(
                        model.confirmTitle,
                        confirmTitle: model.confirmAction,
                        confirmRole: .destructive,
                        layout: .stacked(warnings: model.warnings),
                        onCancel: onCancel,
                        onConfirm: onConfirm
                    )
                }
            }
            .padding(.leading, isNested ? Space.xl : 0)
        }
        .onTapGesture {
            guard model.canSelect else { return }
            onToggle()
        }
        .contextMenu {
            Button(model.selection == .on ? "Take Out of the Selection" : "Add to the Selection", action: onToggle)
                .disabled(model.canSelect == false)
            if let path = model.path {
                Button("Reveal in Finder", systemImage: "folder") { onReveal(path) }
                Button("Copy Path", systemImage: "doc.on.doc") { onCopyPath(path) }
            }
            Divider()
            Button(model.deleteTitle, systemImage: model.deleteIcon, role: .destructive, action: onRequestDelete)
                .disabled(model.canDelete == false)
        }
    }

    @ViewBuilder
    private var size: some View {
        Group {
            if model.isBusy || model.isMeasuring {
                ProgressView()
                    .controlSize(.small)
            } else if let sizeText = model.sizeText {
                Text(sizeText)
                    .font(Typo.body.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .fixedSize()
            }
        }
        .frame(minWidth: Self.sizeColumnWidth, alignment: .trailing)
    }
}

#Preview {
    DiskCleanupRow(model: .preview, isNested: false, isConfirming: true, onToggle: {}, onReveal: { _ in }, onCopyPath: { _ in }, onRequestDelete: {}, onCancel: {}, onConfirm: {})
        .previewEnvironment()
}
