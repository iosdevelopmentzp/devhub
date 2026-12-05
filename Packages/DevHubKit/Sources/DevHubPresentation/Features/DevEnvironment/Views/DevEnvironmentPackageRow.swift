import SwiftUI
import DevHubDomain
import DevHubUI

struct DevEnvironmentPackageRow: View {
    let model: DevEnvironmentPackageRowModel
    let onCopy: (String) -> Void

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: Space.s) {
                    Text(model.name)
                        .font(Typo.mono.weight(.semibold))
                        .lineLimit(1)
                    Text(model.version)
                        .font(Typo.meta)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .fixedSize()
                }
                if let summary = model.summary {
                    Text(summary)
                        .font(Typo.meta)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .hintWhenTruncated(summary)
                }
                if let command = model.upgradeCommand {
                    Text(command)
                        .font(Typo.mono)
                        .textSelection(.enabled)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let command = model.upgradeCommand {
                IconButton(systemImage: "doc.on.doc", help: "Copy \(command)", tint: .secondary) { onCopy(command) }
            }
        }
        .padding(.vertical, Space.xs + 1)
        .contextMenu {
            Button("Copy Name") { onCopy(model.name) }
            if let command = model.upgradeCommand {
                Button("Copy Command") { onCopy(command) }
            }
        }
    }
}

#Preview {
    DevEnvironmentPackageRow(model: .preview, onCopy: { _ in })
        .padding()
        .frame(width: 600)
}
