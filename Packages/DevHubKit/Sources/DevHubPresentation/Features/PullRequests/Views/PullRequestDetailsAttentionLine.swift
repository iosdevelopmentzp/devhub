import SwiftUI
import DevHubUI

struct PullRequestDetailsAttentionLine: View {
    let model: PullRequestDetailsAttention
    let onSelect: (PullRequestDetailsAnchor) -> Void

    var body: some View {
        HStack(alignment: .center, spacing: Space.m) {
            Label("Needs attention", systemImage: "exclamationmark.circle.fill")
                .font(Typo.label.weight(.semibold))
                .foregroundStyle(Tint.orange.color)
                .fixedSize()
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
            if let launch = model.launch {
                AILaunchPoint(request: launch)
            }
        }
        .padding(Space.m)
        .background(Tint.orange.color.opacity(0.07), in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).strokeBorder(Tint.orange.color.opacity(0.25)))
    }
}

#Preview {
    PullRequestDetailsAttentionLine(model: .preview, onSelect: { _ in })
        .previewEnvironment()
        .padding()
        .frame(width: 640)
}
