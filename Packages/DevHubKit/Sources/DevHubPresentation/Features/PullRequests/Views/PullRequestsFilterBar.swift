import SwiftUI
import DevHubDomain
import DevHubUI

struct PullRequestsFilterBar: View {
    let chips: [PullRequestFilterChipModel]
    let onRemove: (PullRequestFilterChipModel.Kind) -> Void
    let onClear: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: Space.s) {
            FlowLayout(spacing: Space.s - 2) {
                ForEach(chips) { chip in
                    RemovableChip(chip.title, systemImage: chip.systemImage, removeHint: "Remove this filter") {
                        onRemove(chip.kind)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if chips.count > 1 {
                Button("Clear all", action: onClear)
                    .buttonStyle(LinkButtonStyle(.accent))
                    .fixedSize()
            }
        }
        .padding(.horizontal, Space.gutter)
        .padding(.vertical, Space.s - 2)
        .background(Theme.base)
    }
}

#Preview {
    PullRequestsFilterBar(
        chips: [
            PullRequestFilterChipModel(kind: .targetBranch, title: "into dev", systemImage: "arrow.triangle.branch"),
            PullRequestFilterChipModel(kind: .onlyConflicts, title: "with conflicts", systemImage: "exclamationmark.triangle")
        ],
        onRemove: { _ in },
        onClear: {}
    )
    .frame(width: 720)
}
