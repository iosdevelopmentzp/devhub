import SwiftUI
import DevHubDomain
import DevHubUI

struct GitHeaderFactsLine: View {
    let model: GitHeaderModel
    let onShowStash: () -> Void

    var body: some View {
        FlowLayout(spacing: Space.m, lineSpacing: Space.xs) {
            if let ticket = model.ticket {
                TicketChip(model: ticket, isPlain: true)
            }
            if let upstream = model.upstreamFact {
                ModelTag(model: upstream, isPlain: true)
                    .copyOnClick(upstream.text, label: upstream.text)
            }
            if let base = model.baseFact {
                ModelTag(model: base, isPlain: true)
            }
            if let stash = model.stashFact {
                Button(action: onShowStash) {
                    ModelTag(model: stash, isPlain: true)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

#Preview {
    GitHeaderFactsLine(model: .preview, onShowStash: {})
        .padding(Space.gutter)
        .frame(width: 640)
        .previewEnvironment()
}
