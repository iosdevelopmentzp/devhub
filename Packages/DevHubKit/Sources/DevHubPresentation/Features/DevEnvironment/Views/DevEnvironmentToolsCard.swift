import SwiftUI
import DevHubDomain
import DevHubUI

struct DevEnvironmentToolsCard: View {
    let sections: [DevEnvironmentToolSectionModel]?
    let filterText: String
    let onCopyPath: (String) -> Void
    let onReveal: (String) -> Void

    var body: some View {
        SectionCard("Tools", systemImage: "hammer", count: count, isExpanded: nil) {
            if let sections {
                if sections.isEmpty {
                    DevEnvironmentNoMatch(filterText: filterText)
                } else {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(sections) { section in
                            Text(section.title)
                                .font(Typo.micro)
                                .foregroundStyle(.secondary)
                                .textCase(.uppercase)
                                .padding(.top, Space.s)
                                .padding(.bottom, Space.xs)
                            ForEach(section.rows) { row in
                                DevEnvironmentToolRow(model: row, onCopyPath: onCopyPath, onReveal: onReveal)
                                Divider()
                            }
                        }
                    }
                }
            } else {
                SkeletonRows(count: 4)
            }
        }
    }

    private var count: String? {
        sections.map { "\($0.reduce(0) { $0 + $1.rows.count })" }
    }
}

#Preview {
    DevEnvironmentToolsCard(
        sections: [DevEnvironmentToolSectionModel(id: .languages, title: "Languages", rows: [.preview])],
        filterText: "",
        onCopyPath: { _ in },
        onReveal: { _ in }
    )
    .padding()
    .frame(width: 640)
}
