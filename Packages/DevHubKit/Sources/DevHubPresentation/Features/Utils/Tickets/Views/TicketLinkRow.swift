import SwiftUI
import DevHubDomain
import DevHubUI

struct TicketLinkRow: View {
    @Environment(AppActions.self) private var appActions

    let model: TicketLinkModel

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s - 2) {
            if let relation = model.relation {
                Text(relation)
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
                    .fixedSize()
            }
            StatusBadge(model: model.statusTag)
            Text(model.key)
                .font(Typo.mono.weight(.semibold))
                .foregroundStyle(.secondary)
                .copyOnClick(model.key, label: model.key)
            Text(model.summary)
                .font(Typo.label)
                .lineLimit(1)
                .truncationMode(.tail)
                .hintWhenTruncated(model.summary)
            if let url = model.url {
                Button {
                    appActions.open(url)
                } label: {
                    Image(systemName: "arrow.up.forward.square")
                        .font(Typo.meta)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .hint("Open \(model.key) in the browser")
            }
        }
    }
}

#Preview {
    TicketLinkRow(model: .preview)
        .padding()
        .previewEnvironment()
}
