import SwiftUI
import DevHubDomain
import DevHubUI

struct DevEnvironmentPathCard: View {
    @Binding var scope: DevEnvironmentPathScope
    let rows: [DevEnvironmentPathRowModel]?
    let filterText: String
    let onCopyPath: (String) -> Void
    let onReveal: (String) -> Void

    private static let items = [
        SegmentedTabItem(id: DevEnvironmentPathScope.terminal, title: "Terminal", systemImage: "terminal"),
        SegmentedTabItem(id: DevEnvironmentPathScope.app, title: "DevHub", systemImage: "app"),
    ]

    var body: some View {
        SectionCard("PATH", systemImage: "point.topleft.down.to.point.bottomright.curvepath", count: rows.map { "\($0.count)" }, isExpanded: nil) {
            SegmentedTabs(selection: $scope, items: Self.items, style: .track)
                .fixedSize()
        } content: {
            VStack(alignment: .leading, spacing: Space.s) {
                Text(scope == .terminal ? DevEnvironmentText.pathHelp : DevEnvironmentText.appPathHelp)
                    .font(Typo.label)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                if let rows {
                    if rows.isEmpty {
                        DevEnvironmentNoMatch(filterText: filterText)
                    } else {
                        VStack(alignment: .leading, spacing: 0) {
                            ForEach(rows) { row in
                                DevEnvironmentPathRow(model: row, onCopyPath: onCopyPath, onReveal: onReveal)
                                Divider()
                            }
                        }
                    }
                } else {
                    SkeletonRows(count: 3)
                }
            }
        }
    }
}

#Preview {
    @Previewable @State var scope = DevEnvironmentPathScope.terminal
    DevEnvironmentPathCard(scope: $scope, rows: [.preview], filterText: "", onCopyPath: { _ in }, onReveal: { _ in })
        .padding()
        .frame(width: 640)
}
