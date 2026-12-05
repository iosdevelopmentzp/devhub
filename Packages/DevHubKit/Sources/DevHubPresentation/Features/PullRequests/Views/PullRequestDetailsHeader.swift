import SwiftUI
import DevHubDomain
import DevHubUI

struct PullRequestDetailsHeader: View {
    let row: PullRequestRowModel
    let isPickingLaunch: Bool
    let detailActions: PullRequestDetailActions
    let onRequestLaunch: () -> Void
    let onCancelLaunch: () -> Void
    let onAction: (PullRequestActionModel.Kind) -> Void
    let onMerge: (_ kind: PullRequestActionModel.Kind, _ squash: Bool, _ removeSourceBranch: Bool) -> Void

    private static let avatarSide: CGFloat = 20

    var body: some View {
        let model = PullRequestDetailsHeaderMapper.model(for: row)
        VStack(alignment: .leading, spacing: Space.s) {
            Text(model.title)
                .font(Typo.display)
                .lineLimit(2)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
                .hintWhenTruncated(model.title)
            peopleLine(model)
            if model.factsText != nil || model.labels.isEmpty == false {
                factsLine(model)
            }
            PullRequestActionBar(
                model: row,
                isPickingLaunch: isPickingLaunch,
                onRequestLaunch: onRequestLaunch,
                onCancelLaunch: onCancelLaunch,
                onAction: onAction,
                onMerge: onMerge,
                onFixThreads: detailActions.fixThreads,
                onConfigAction: detailActions.runConfigAction
            )
        }
        .padding(.horizontal, Space.gutter)
        .padding(.top, Space.m)
        .padding(.bottom, Space.s)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.base)
    }

    private func peopleLine(_ model: PullRequestDetailsHeaderModel) -> some View {
        HStack(spacing: Space.s - 2) {
            if model.author.isEmpty == false {
                Avatar(name: model.author, size: Self.avatarSide)
                Text(model.author)
                    .font(Typo.label.weight(.semibold))
                    .lineLimit(1)
                    .fixedSize()
                    .hint(model.authorHint)
                separator
            }
            Text(model.reference)
                .font(Typo.mono)
                .foregroundStyle(.secondary)
                .fixedSize()
                .copyOnClick(model.reference, label: model.reference)
            separator
            Text(model.sourceBranch)
                .font(Typo.mono)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
                .copyOnClick(model.sourceBranch, label: model.sourceBranch)
            Image(systemName: "arrow.right")
                .font(Typo.micro)
                .foregroundStyle(.secondary)
            Text(model.targetBranch)
                .font(Typo.mono)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .layoutPriority(1)
                .copyOnClick(model.targetBranch, label: model.targetBranch)
            StatusBadge(model: model.status)
            if let ticket = model.ticket {
                TicketChip(model: ticket)
            }
            Spacer(minLength: 0)
        }
    }

    private func factsLine(_ model: PullRequestDetailsHeaderModel) -> some View {
        HStack(spacing: Space.s - 2) {
            if let factsText = model.factsText {
                Text(factsText)
                    .font(Typo.meta.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            ForEach(model.labels, id: \.self) { label in
                PlainTag(label, systemImage: "tag")
            }
            Spacer(minLength: 0)
        }
    }

    private var separator: some View {
        Text("·")
            .font(Typo.meta)
            .foregroundStyle(.tertiary)
    }
}

#Preview {
    PullRequestDetailsHeader(row: .preview, isPickingLaunch: false, detailActions: .preview, onRequestLaunch: {}, onCancelLaunch: {}, onAction: { _ in }, onMerge: { _, _, _ in })
        .previewEnvironment()
        .frame(width: 640)
}
