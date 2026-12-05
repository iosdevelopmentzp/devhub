import SwiftUI
import DevHubDomain
import DevHubUI

struct DiskSelectionBar: View {
    let model: DiskSelectionModel
    let isConfirming: Bool
    let onRequestClean: () -> Void
    let onCancel: () -> Void
    let onConfirm: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            if isConfirming {
                InlineConfirmation(
                    model.confirmTitle,
                    confirmTitle: "Delete",
                    confirmRole: .destructive,
                    layout: .stacked(warnings: model.warnings),
                    onCancel: onCancel,
                    onConfirm: onConfirm
                )
            }
            HStack(spacing: Space.s + 2) {
                Spacer(minLength: Space.s)
                status
                Button("Clean Selected…", role: .destructive, action: onRequestClean)
                    .controlSize(.small)
                    .fixedSize()
                    .disabled(model.canClean == false || isConfirming)
                    .hint(model.cleanHint)
            }
        }
        .padding(.horizontal, Space.gutter)
        .padding(.vertical, Space.s)
        .background(Theme.base)
    }

    @ViewBuilder
    private var status: some View {
        if let progressText = model.progressText {
            HStack(spacing: Space.s - 2) {
                ProgressView()
                    .controlSize(.small)
                Text(progressText)
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
        } else {
            Text(model.summary)
                .font(Typo.body.monospacedDigit())
                .foregroundStyle(.secondary)
                .fixedSize()
        }
    }
}

#Preview {
    DiskSelectionBar(model: .preview, isConfirming: true, onRequestClean: {}, onCancel: {}, onConfirm: {})
        .previewEnvironment()
}
