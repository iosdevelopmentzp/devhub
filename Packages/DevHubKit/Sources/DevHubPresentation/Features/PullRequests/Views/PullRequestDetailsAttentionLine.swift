import SwiftUI
import DevHubUI

struct PullRequestDetailsAttentionLine: View {
    let model: PullRequestDetailsAttention
    let isStacked: Bool
    let onSelect: (PullRequestDetailsAnchor) -> Void

    var body: some View {
        Group {
            if isStacked {
                VStack(alignment: .leading, spacing: Space.s) {
                    HStack(alignment: .center, spacing: Space.m) {
                        title
                        Spacer(minLength: 0)
                        launch
                    }
                    chips
                }
            } else {
                HStack(alignment: .center, spacing: Space.m) {
                    title
                    chips
                    launch
                }
            }
        }
        .padding(Space.m)
        .background(Tint.orange.color.opacity(0.07), in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).strokeBorder(Tint.orange.color.opacity(0.25)))
    }

    private var title: some View {
        Label("Needs attention", systemImage: "exclamationmark.circle.fill")
            .font(Typo.label.weight(.semibold))
            .foregroundStyle(Tint.orange.color)
            .fixedSize()
    }

    private var chips: some View {
        FlowLayout(spacing: Space.s - 2) {
            ForEach(model.items) { item in
                Button {
                    onSelect(item.anchor)
                } label: {
                    Tag(item.text, tint: item.tint.color, systemImage: item.systemImage)
                }
                .buttonStyle(.plain)
                .hint(item.hint)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var launch: some View {
        if let launch = model.launch {
            AILaunchPoint(request: launch)
        }
    }
}

#Preview {
    VStack(spacing: Space.m) {
        PullRequestDetailsAttentionLine(model: .preview, isStacked: false, onSelect: { _ in })
        PullRequestDetailsAttentionLine(model: .preview, isStacked: true, onSelect: { _ in })
    }
    .previewEnvironment()
    .padding()
    .frame(width: 640)
}
