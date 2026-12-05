import SwiftUI
import DevHubDomain
import DevHubUI

struct DiskVolumeCard: View {
    let model: DiskVolumeModel
    let onScan: () -> Void

    var body: some View {
        PanelCard {
            VStack(alignment: .leading, spacing: Space.s + 2) {
                HStack(alignment: .center, spacing: Space.s + 2) {
                    IconTile(systemImage: "internaldrive", tint: .secondary, size: 32)
                    VStack(alignment: .leading, spacing: Space.xs / 2) {
                        Text(model.title)
                            .font(Typo.rowTitle)
                            .lineLimit(1)
                        if let capacityText = model.capacityText {
                            Text(capacityText)
                                .font(Typo.meta.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer(minLength: Space.s)
                    found
                    Button("Scan Again", systemImage: "arrow.clockwise", action: onScan)
                        .controlSize(.small)
                        .fixedSize()
                        .disabled(model.canScan == false)
                        .hint("Reads the folders and measures them again")
                }
                if model.segments.isEmpty == false {
                    DiskUsageBar(segments: model.segments)
                    legend
                }
            }
        }
    }

    private var found: some View {
        VStack(alignment: .trailing, spacing: Space.xs / 2) {
            if let foundText = model.foundText {
                Text(foundText)
                    .font(Typo.display.monospacedDigit())
            }
            HStack(spacing: Space.xs + 1) {
                if model.isScanning {
                    ProgressView()
                        .controlSize(.mini)
                }
                Text(model.foundCaption)
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
            }
        }
        .fixedSize()
    }

    private var legend: some View {
        FlowLayout(spacing: Space.gutter) {
            ForEach(model.segments) { segment in
                HStack(spacing: Space.xs + 1) {
                    StatusDot(color: segment.tint.color)
                    Text(segment.title)
                        .font(Typo.meta)
                        .foregroundStyle(.secondary)
                    Text(segment.valueText)
                        .font(Typo.meta.monospacedDigit())
                }
                .fixedSize()
            }
        }
    }
}

#Preview {
    DiskVolumeCard(model: .preview, onScan: {})
        .padding()
        .previewEnvironment()
}
