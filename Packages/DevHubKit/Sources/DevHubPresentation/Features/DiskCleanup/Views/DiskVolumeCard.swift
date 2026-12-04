import SwiftUI
import DevHubDomain
import DevHubUI

struct DiskVolumeCard: View {
    let model: DiskVolumeModel
    let onScan: () -> Void

    var body: some View {
        PanelCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .center, spacing: 10) {
                    IconTile(systemImage: "internaldrive", tint: .secondary, size: 32)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(model.title)
                            .font(.callout.weight(.semibold))
                            .lineLimit(1)
                        if let capacityText = model.capacityText {
                            Text(capacityText)
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer(minLength: 8)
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
        VStack(alignment: .trailing, spacing: 2) {
            if let foundText = model.foundText {
                Text(foundText)
                    .font(.title3.weight(.semibold).monospacedDigit())
            }
            HStack(spacing: 5) {
                if model.isScanning {
                    ProgressView()
                        .controlSize(.mini)
                }
                Text(model.foundCaption)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .fixedSize()
    }

    private var legend: some View {
        FlowLayout(spacing: 14) {
            ForEach(model.segments) { segment in
                HStack(spacing: 5) {
                    StatusDot(color: segment.tint.color)
                    Text(segment.title)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(segment.valueText)
                        .font(.caption.monospacedDigit())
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
