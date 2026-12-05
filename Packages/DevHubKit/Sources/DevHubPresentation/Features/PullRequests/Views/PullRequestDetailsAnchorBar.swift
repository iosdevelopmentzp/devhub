import SwiftUI
import DevHubUI

struct PullRequestDetailsAnchorBar<Trailing: View>: View {
    let chips: [PullRequestDetailsAnchorChip]
    let onSelect: (PullRequestDetailsAnchor) -> Void
    @ViewBuilder let trailing: () -> Trailing

    var body: some View {
        HStack(spacing: Space.xs) {
            ForEach(chips) { chip in
                Button {
                    onSelect(chip.id)
                } label: {
                    HStack(spacing: Space.xs + 1) {
                        Text(chip.title)
                            .font(Typo.label.weight(.medium))
                            .foregroundStyle(.secondary)
                        if let count = chip.count {
                            CountBadge(count)
                        }
                    }
                    .padding(.horizontal, Space.s)
                    .padding(.vertical, Space.xs)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .fixedSize()
                .hint(chip.hint)
            }
            Spacer(minLength: Space.s)
            trailing()
        }
        .padding(.horizontal, Space.gutter - Space.s)
        .padding(.vertical, Space.xs)
        .background(Theme.base)
    }
}

#Preview {
    PullRequestDetailsAnchorBar(chips: PullRequestDetailsAnchorMapper.chips(threadCount: 2, hasChecks: true, fileCount: 7, words: .gitLab), onSelect: { _ in }) {
        IconButton(systemImage: "arrow.clockwise", help: "Refresh") {}
    }
    .frame(width: 640)
}
