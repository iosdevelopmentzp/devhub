import SwiftUI
import DevHubDomain
import DevHubUI

struct ProjectDependencyFindingsCard: View {
    let findings: [ProjectDependencyFindingModel]
    let onCopy: (String) -> Void
    let onShow: (String) -> Void

    @State private var isExpanded = true

    var body: some View {
        SectionCard("Problems", systemImage: "stethoscope", count: "\(findings.count)", isExpanded: $isExpanded) {
            EmptyView()
        } content: {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(findings) { finding in
                    ProjectDependencyFindingRow(model: finding, onCopy: onCopy, onShow: onShow)
                    if finding.id != findings.last?.id {
                        Divider()
                    }
                }
            }
        }
    }
}

#Preview {
    ProjectDependencyFindingsCard(findings: [.preview], onCopy: { _ in }, onShow: { _ in })
        .padding()
        .frame(width: 640)
        .background(Theme.surface)
}
