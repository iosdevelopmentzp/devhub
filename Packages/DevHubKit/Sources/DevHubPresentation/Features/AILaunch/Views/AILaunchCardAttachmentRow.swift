import SwiftUI
import DevHubUI

struct AILaunchCardAttachmentRow: View {
    let model: AILaunchCardAttachment
    let onToggle: (Bool) -> Void

    var body: some View {
        Toggle(isOn: Binding(get: { model.isOn }, set: onToggle)) {
            HStack(spacing: Space.s) {
                Image(systemName: model.icon)
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
                    .frame(width: 14)
                Text(model.title)
                    .font(Typo.label)
                    .lineLimit(1)
                Text(model.detail)
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
        }
        .toggleStyle(.checkbox)
    }
}

#Preview {
    AILaunchCardAttachmentRow(model: AILaunchCardModel.preview.attachments[0], onToggle: { _ in })
        .padding(Space.gutter)
}
