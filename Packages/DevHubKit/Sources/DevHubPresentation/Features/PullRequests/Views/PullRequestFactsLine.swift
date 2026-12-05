import SwiftUI
import DevHubUI

struct PullRequestFactsLine: View {
    let model: PullRequestRowModel
    let isNarrow: Bool

    var body: some View {
        Group {
            if isNarrow {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: Space.xs + 1) {
                        lead
                        size
                    }
                    HStack(spacing: Space.xs + 1) {
                        branches
                    }
                }
            } else {
                HStack(spacing: Space.xs + 1) {
                    lead
                    separator
                    branches
                    size
                }
            }
        }
        .font(Typo.meta)
        .foregroundStyle(.secondary)
        .lineLimit(1)
    }

    @ViewBuilder
    private var lead: some View {
        if let stateTag = model.stateTag {
            ModelTag(model: stateTag, isPlain: true)
            separator
        }
        Text(model.reference)
            .monospacedDigit()
            .fixedSize()
            .copyOnClick(model.reference, label: model.reference)
        if model.author.isEmpty == false {
            separator
            Text(model.author)
                .foregroundStyle(model.authorTint?.color ?? .secondary)
                .layoutPriority(1)
                .hint(model.authorHint)
        }
    }

    @ViewBuilder
    private var size: some View {
        if let sizeText = model.sizeText {
            separator
            Text(sizeText)
                .monospacedDigit()
                .hint(model.statsText)
        }
    }

    @ViewBuilder
    private var branches: some View {
        Text(model.sourceBranch)
            .font(Typo.mono)
            .truncationMode(.middle)
            .copyOnClick(model.sourceBranch, label: model.sourceBranch)
        Image(systemName: "arrow.right")
            .font(Typo.micro)
        Text(model.targetBranch)
            .font(Typo.mono)
            .truncationMode(.middle)
            .layoutPriority(1)
            .copyOnClick(model.targetBranch, label: model.targetBranch)
    }

    private var separator: some View {
        Text("·")
            .foregroundStyle(.tertiary)
    }
}

#Preview {
    VStack(alignment: .leading, spacing: Space.m) {
        PullRequestFactsLine(model: .preview, isNarrow: false)
        PullRequestFactsLine(model: .preview, isNarrow: true)
    }
    .previewEnvironment()
    .padding()
    .frame(width: 560)
}
