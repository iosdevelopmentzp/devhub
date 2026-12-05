import SwiftUI
import DevHubDomain
import DevHubUI

struct DevEnvironmentFindingsCard: View {
    let findings: [DevEnvironmentFindingModel]
    let hasRead: Bool
    let onCopy: (String) -> Void

    var body: some View {
        SectionCard("Problems", systemImage: "stethoscope", count: findings.isEmpty ? nil : "\(findings.count)", isExpanded: nil) {
            content
        }
    }

    @ViewBuilder
    private var content: some View {
        if findings.isEmpty {
            HStack(spacing: Space.s) {
                if hasRead {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    Text("Nothing to fix. The setup of this Mac looks right.")
                } else {
                    ProgressView()
                        .controlSize(.small)
                    Text("Checking the setup…")
                }
            }
            .font(Typo.body)
            .foregroundStyle(.secondary)
        } else {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(findings) { finding in
                    DevEnvironmentFindingRow(model: finding, onCopy: onCopy)
                    if finding.id != findings.last?.id {
                        Divider()
                    }
                }
            }
        }
    }
}

#Preview {
    VStack {
        DevEnvironmentFindingsCard(findings: [.preview], hasRead: true, onCopy: { _ in })
        DevEnvironmentFindingsCard(findings: [], hasRead: true, onCopy: { _ in })
    }
    .padding()
    .frame(width: 640)
    .background(Theme.surface)
}
