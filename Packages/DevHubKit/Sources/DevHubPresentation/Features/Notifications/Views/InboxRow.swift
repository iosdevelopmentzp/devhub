import SwiftUI
import DevHubDomain
import DevHubUI

struct InboxRow: View {
    @Environment(AppActions.self) private var appActions

    let model: InboxRowModel
    let onDone: () -> Void

    private static let markSide: CGFloat = 28
    private static let lineSpacing: CGFloat = 2
    private static let actionSpacing: CGFloat = 2

    var body: some View {
        RowContainer(verticalPadding: Space.s - 1, isHighlighted: false) { isHovered in
            HStack(alignment: .top, spacing: Space.m) {
                leadingMark
                VStack(alignment: .leading, spacing: Self.lineSpacing) {
                    Text(model.title)
                        .font(Typo.body.weight(.medium))
                        .lineLimit(2)
                    if model.detail.isEmpty == false {
                        Text(model.detail)
                            .font(Typo.meta)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                }
                Spacer(minLength: Space.s)
                if let dateText = model.dateText {
                    Text(dateText)
                        .font(Typo.meta)
                        .foregroundStyle(.secondary)
                        .fixedSize()
                }
                HoverActions(isVisible: isHovered, count: 3, spacing: Self.actionSpacing) {
                    if let iid = model.pullRequestIID, let openHint = model.openHint {
                        IconButton(systemImage: "arrow.up.right", help: openHint) {
                            appActions.showPullRequest(iid: iid)
                        }
                    }
                    IconButton(systemImage: "safari", help: "Open in the browser") {
                        appActions.open(model.webURL)
                    }
                    .disabled(model.webURL == nil)
                    IconButton(systemImage: "checkmark", help: model.doneHint) {
                        onDone()
                    }
                    .disabled(model.isBusy)
                }
            }
        }
        .contextMenu {
            if let iid = model.pullRequestIID, let openHint = model.openHint {
                Button(openHint, systemImage: "arrow.up.right") { appActions.showPullRequest(iid: iid) }
            }
            Button("Open in Browser", systemImage: "safari") { appActions.open(model.webURL) }
                .disabled(model.webURL == nil)
            Button("Mark as Done", systemImage: "checkmark") { onDone() }
                .disabled(model.isBusy)
        }
    }

    @ViewBuilder
    private var leadingMark: some View {
        if let author = model.author {
            Avatar(name: author, size: Self.markSide)
                .hint("\(author) · \(model.iconHint)")
        } else {
            IconTile(systemImage: model.icon, tint: model.iconTint.color, size: Self.markSide)
                .hint(model.iconHint)
        }
    }
}

#Preview {
    InboxRow(model: .preview) {}
        .previewEnvironment()
}
