import SwiftUI
import DevHubUI

struct PullRequestTagsFlow: View {
    @Environment(Toaster.self) private var toaster
    @Environment(AppActions.self) private var appActions

    let model: PullRequestRowModel
    let onLabel: ((String) -> Void)?

    var body: some View {
        FlowLayout(spacing: Space.s, lineSpacing: Space.xs) {
            ForEach(model.tags, id: \.self) { tag in
                ModelTag(model: tag, isPlain: model.usesPlainTags)
            }
            if let ticket = model.ticket {
                Button {
                    guard let url = ticket.url else {
                        toaster.copy(ticket.key, label: ticket.key)
                        return
                    }
                    appActions.open(url)
                } label: {
                    PlainTag(ticket.key, systemImage: "ticket")
                }
                .buttonStyle(.plain)
                .hint(ticket.hint)
            }
            ForEach(model.facts, id: \.self) { fact in
                ModelTag(model: fact, isPlain: true)
            }
            ForEach(model.labelTags, id: \.self) { tag in
                if let onLabel {
                    Button {
                        onLabel(tag.text)
                    } label: {
                        ModelTag(model: tag, isPlain: true)
                    }
                    .buttonStyle(.plain)
                } else {
                    ModelTag(model: tag, isPlain: true)
                }
            }
        }
    }
}

#Preview {
    PullRequestTagsFlow(model: .preview, onLabel: { _ in })
        .previewEnvironment()
        .padding()
        .frame(width: 560)
}
