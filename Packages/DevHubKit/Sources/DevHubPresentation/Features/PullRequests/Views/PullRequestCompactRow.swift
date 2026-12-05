import SwiftUI
import DevHubUI

struct PullRequestCompactRow: View {
    @Environment(Toaster.self) private var toaster
    @Environment(AppActions.self) private var appActions
    @Environment(\.codeHostWords) private var words

    let model: PullRequestCompactRowModel
    let isSelected: Bool
    let onToggle: () -> Void

    private static let avatarSide: CGFloat = 18
    static let textInset: CGFloat = avatarSide + Space.s
    private static let stripeWidth: CGFloat = 3

    var body: some View {
        RowContainer(verticalPadding: Space.xs + 2, isHighlighted: isSelected) { _ in
            HStack(spacing: Space.s) {
                Avatar(name: model.avatarName, size: Self.avatarSide)
                if let stateTag = model.stateTag {
                    ModelTag(model: stateTag, isPlain: true)
                }
                Text(model.title)
                    .font(Typo.rowTitle)
                    .lineLimit(1)
                    .hintWhenTruncated(model.title)
                Text(model.reference)
                    .font(Typo.meta.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .fixedSize()
                    .copyOnClick(model.reference, label: model.reference)
                Spacer(minLength: Space.s)
                ForEach(model.signals, id: \.self) { signal in
                    ModelTag(model: signal, isPlain: true)
                }
                if model.author.isEmpty == false {
                    Text(model.author)
                        .font(Typo.meta)
                        .foregroundStyle(model.authorTint?.color ?? .secondary)
                        .lineLimit(1)
                        .fixedSize()
                }
                PullRequestStatusColumn(model: model.status, pipelineURL: model.pipelineURL)
            }
            .contentShape(Rectangle())
            .onTapGesture(perform: onToggle)
        }
        .overlay(alignment: .leading) {
            if model.isNew {
                RoundedRectangle(cornerRadius: Self.stripeWidth / 2, style: .continuous)
                    .fill(Color.accentColor)
                    .frame(width: Self.stripeWidth)
                    .padding(.vertical, Space.xs)
                    .padding(.leading, 2)
                    .hint("Updated since your last visit")
            }
        }
        .contextMenu {
            Button(words.openTitle, systemImage: "globe") { appActions.open(model.webURL) }
            Button("Copy Link", systemImage: "link") {
                guard let url = model.webURL else { return }
                toaster.copy(url.absoluteString, label: model.reference)
            }
            Button("Copy Link with Title", systemImage: "text.bubble") { toaster.copy(model.linkText, label: "Link with title") }
        }
    }
}

#Preview {
    PullRequestCompactRow(model: .preview, isSelected: false, onToggle: {})
        .previewEnvironment()
}
