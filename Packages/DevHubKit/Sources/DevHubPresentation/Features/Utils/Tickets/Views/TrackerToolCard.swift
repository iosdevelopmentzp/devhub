import SwiftUI
import DevHubDomain
import DevHubUI

struct TrackerToolCard: View {
    let model: TrackerToolModel
    let onCheckAgain: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: Space.s + 2) {
            icon
            VStack(alignment: .leading, spacing: Space.xs) {
                Text(model.title)
                    .font(Typo.rowTitle)
                if model.detail.isEmpty == false {
                    Text(model.detail)
                        .font(Typo.meta)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let command = model.command {
                    Text(command)
                        .font(Typo.mono)
                        .copyOnClick(command, label: "command")
                }
            }
            Spacer(minLength: Space.s)
            if model.showsCheckAgain {
                Button("Check Again", action: onCheckAgain)
                    .controlSize(.small)
                    .fixedSize()
                    .hint("Looks for jira, its config file and the API token again.")
            }
        }
        .padding(Space.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                .fill(model.tint.color.opacity(0.08))
        )
    }

    @ViewBuilder
    private var icon: some View {
        if model.isWorking {
            ProgressView()
                .controlSize(.small)
        } else {
            Image(systemName: model.icon)
                .font(Typo.rowTitle)
                .foregroundStyle(model.tint.color)
        }
    }
}

#Preview {
    TrackerToolCard(model: .preview, onCheckAgain: {})
        .padding()
        .previewEnvironment()
}
