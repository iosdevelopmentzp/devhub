import SwiftUI
import DevHubDomain
import DevHubUI

struct ListeningPortRow: View {
    let model: ListeningPortRowModel
    let isConfirming: Bool
    let onOpen: () -> Void
    let onCopyAddress: () -> Void
    let onCopyPID: () -> Void
    let onRequestStop: () -> Void
    let onCancel: () -> Void
    let onConfirm: () -> Void
    let onForceStop: () -> Void
    let onDismissForceStop: () -> Void

    private static let portColumnWidth: CGFloat = 52

    var body: some View {
        RowContainer(verticalPadding: 7) { isHovered in
            VStack(alignment: .leading, spacing: Space.s) {
                HStack(alignment: .center, spacing: Space.s + 2) {
                    Text(model.portText)
                        .font(Typo.rowTitle.monospacedDigit())
                        .frame(minWidth: Self.portColumnWidth, alignment: .leading)
                        .fixedSize()
                    info
                    Spacer(minLength: Space.s)
                    if model.isBusy {
                        ProgressView()
                            .controlSize(.small)
                    }
                    HoverActions(isVisible: isHovered && isConfirming == false && model.isBusy == false, count: 4, spacing: 2) {
                        IconButton(systemImage: "safari", help: "Open \(model.link) in the browser", action: onOpen)
                        IconButton(systemImage: "doc.on.doc", help: "Copy \(model.link)", action: onCopyAddress)
                        IconButton(systemImage: "stop.circle", help: model.stopHint, tint: .red, action: onRequestStop)
                            .disabled(model.canStop == false)
                        OverflowMenu {
                            menuItems
                        }
                    }
                }
                if isConfirming {
                    InlineConfirmation(
                        model.confirmTitle,
                        confirmTitle: "Stop",
                        confirmRole: .destructive,
                        onCancel: onCancel,
                        onConfirm: onConfirm
                    )
                } else if model.canForceStop {
                    InlineConfirmation(
                        model.forceStopTitle,
                        confirmTitle: "Force Stop",
                        confirmRole: .destructive,
                        onCancel: onDismissForceStop,
                        onConfirm: onForceStop
                    )
                }
            }
        }
        .contextMenu {
            menuItems
        }
    }

    private var info: some View {
        VStack(alignment: .leading, spacing: Space.xs / 2) {
            HStack(spacing: Space.s - 2) {
                Text(model.title)
                    .font(Typo.rowTitle)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .hintWhenTruncated(model.title)
                Text(model.pidText)
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
                    .fixedSize()
                StatusBadge(model: model.scope)
                if let owner = model.ownerTag {
                    ModelTag(model: owner)
                }
            }
            HStack(spacing: 0) {
                Text(model.detail)
                    .fixedSize()
                if model.command.isEmpty == false {
                    Text(" · \(model.command)")
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .hintWhenTruncated(model.detailHint)
                }
            }
            .font(Typo.mono)
            .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var menuItems: some View {
        Button("Open in Browser", systemImage: "safari", action: onOpen)
        Button("Copy Address", systemImage: "doc.on.doc", action: onCopyAddress)
        Button("Copy PID", systemImage: "number", action: onCopyPID)
        Divider()
        Button("Stop…", systemImage: "stop.circle", role: .destructive, action: onRequestStop)
            .disabled(model.canStop == false)
    }
}

#Preview {
    ListeningPortRow(
        model: .preview,
        isConfirming: true,
        onOpen: {},
        onCopyAddress: {},
        onCopyPID: {},
        onRequestStop: {},
        onCancel: {},
        onConfirm: {},
        onForceStop: {},
        onDismissForceStop: {}
    )
    .previewEnvironment()
}
