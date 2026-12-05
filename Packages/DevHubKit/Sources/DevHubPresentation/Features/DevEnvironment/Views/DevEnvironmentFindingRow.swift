import SwiftUI
import DevHubDomain
import DevHubUI

struct DevEnvironmentFindingRow: View {
    let model: DevEnvironmentFindingModel
    let onCopy: (String) -> Void

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s) {
            Image(systemName: model.systemImage)
                .font(Typo.body)
                .foregroundStyle(model.tint.color)
            VStack(alignment: .leading, spacing: Space.xs) {
                Text(model.title)
                    .font(Typo.rowTitle)
                    .fixedSize(horizontal: false, vertical: true)
                Text(model.reason)
                    .font(Typo.label)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Text(model.action)
                    .font(Typo.label)
                    .fixedSize(horizontal: false, vertical: true)
                if let command = model.command {
                    commandBox(command)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, Space.s)
        .textSelection(.enabled)
    }

    private func commandBox(_ text: String) -> some View {
        HStack(spacing: Space.s) {
            Text(text)
                .font(Typo.mono)
                .lineLimit(2)
                .truncationMode(.middle)
                .frame(maxWidth: .infinity, alignment: .leading)
            IconButton(systemImage: "doc.on.doc", help: "Copy the command", tint: .secondary) {
                onCopy(text)
            }
        }
        .padding(.horizontal, Space.s)
        .padding(.vertical, Space.xs)
        .background(Theme.subtle, in: RoundedRectangle(cornerRadius: Radius.small, style: .continuous))
        .contextMenu {
            Button("Copy Command") { onCopy(text) }
        }
    }
}

#Preview {
    DevEnvironmentFindingRow(model: .preview, onCopy: { _ in })
        .padding()
        .frame(width: 600)
}
