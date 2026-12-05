import SwiftUI
import DevHubDomain
import DevHubUI

struct GitStepDetailLine<Request: View, Checks: View>: View {
    let model: GitStepDetailModel
    let onAction: (GitStepAction) -> Void
    let onClose: () -> Void
    @ViewBuilder let request: () -> Request
    @ViewBuilder let checks: () -> Checks

    var body: some View {
        HStack(spacing: Space.s) {
            content
                .frame(maxWidth: .infinity, alignment: .leading)
            IconButton(systemImage: "xmark", help: "Close the details of this step", action: onClose)
        }
        .padding(.leading, Space.s)
        .padding(.vertical, Space.xs)
        .background(Theme.subtle, in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
    }

    @ViewBuilder
    private var content: some View {
        switch model.content {
        case .actions(let text, let actions):
            HStack(spacing: Space.s) {
                Text(text)
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .hintWhenTruncated(text)
                Spacer(minLength: Space.s)
                ForEach(actions) { action in
                    Button(action.title, systemImage: action.systemImage) { onAction(action.id) }
                        .fixedSize()
                        .disabled(action.isDisabled)
                        .hint(action.hint)
                }
            }
            .controlSize(.small)
        case .request:
            request()
        case .checks:
            checks()
        case .note(let text):
            Text(text)
                .font(Typo.meta)
                .foregroundStyle(.secondary)
        }
    }
}

#Preview {
    GitStepDetailLine(model: .preview, onAction: { _ in }, onClose: {}) {
        EmptyView()
    } checks: {
        EmptyView()
    }
    .padding(Space.gutter)
    .frame(width: 640)
    .previewEnvironment()
}
