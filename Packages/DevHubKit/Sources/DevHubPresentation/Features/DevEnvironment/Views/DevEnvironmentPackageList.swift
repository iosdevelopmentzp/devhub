import SwiftUI
import DevHubDomain
import DevHubUI

struct DevEnvironmentPackageList: View {
    let title: String
    let rows: [DevEnvironmentPackageRowModel]
    @Binding var isExpanded: Bool
    let onCopy: (String) -> Void

    var body: some View {
        if rows.isEmpty == false {
            VStack(alignment: .leading, spacing: 0) {
                Button {
                    withAnimation(Motion.fold) { isExpanded.toggle() }
                } label: {
                    HStack(spacing: Space.xs) {
                        Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                            .font(Typo.micro)
                            .frame(width: Space.m)
                        Text(title)
                            .font(Typo.label.weight(.semibold))
                        CountBadge(rows.count)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .hint(isExpanded ? "Hide \(title)" : "Show \(title)")
                .padding(.vertical, Space.xs)
                if isExpanded {
                    ForEach(rows) { row in
                        DevEnvironmentPackageRow(model: row, onCopy: onCopy)
                        Divider()
                    }
                }
            }
        }
    }
}

#Preview {
    @Previewable @State var isExpanded = true
    DevEnvironmentPackageList(title: "Installed by you", rows: [.preview], isExpanded: $isExpanded, onCopy: { _ in })
        .padding()
        .frame(width: 600)
}
