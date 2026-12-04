import SwiftUI
import DevHubDomain
import DevHubUI

struct DiskSelectionBar: View {
    let model: DiskSelectionModel
    let isConfirming: Bool
    let onSelect: (DiskCleanupPreset) -> Void
    let onRequestClean: () -> Void
    let onCancel: () -> Void
    let onConfirm: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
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
            HStack(spacing: 10) {
                Text("Select")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Button("Recommended") { onSelect(.recommended) }
                    .buttonStyle(LinkButtonStyle(.accent))
                    .hint("Leftovers that nothing uses: DerivedData of deleted projects, unavailable simulators, simulator logs")
                Button("All Safe") { onSelect(.safe) }
                    .buttonStyle(LinkButtonStyle(.accent))
                    .hint("Everything that a tool makes or downloads again. Not archives, simulator data or runtimes")
                Button("None") { onSelect(.none) }
                    .buttonStyle(LinkButtonStyle(.accent))
                    .hint("Clears the selection")
                Spacer(minLength: 8)
                status
                Button("Clean Selected…", role: .destructive, action: onRequestClean)
                    .controlSize(.small)
                    .fixedSize()
                    .disabled(model.canClean == false || isConfirming)
                    .hint(model.cleanHint)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(Theme.base)
    }

    @ViewBuilder
    private var status: some View {
        if let progressText = model.progressText {
            HStack(spacing: 6) {
                ProgressView()
                    .controlSize(.small)
                Text(progressText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
        } else {
            Text(model.summary)
                .font(.callout.monospacedDigit())
                .foregroundStyle(.secondary)
                .fixedSize()
        }
    }
}

#Preview {
    DiskSelectionBar(model: .preview, isConfirming: true, onSelect: { _ in }, onRequestClean: {}, onCancel: {}, onConfirm: {})
        .previewEnvironment()
}
