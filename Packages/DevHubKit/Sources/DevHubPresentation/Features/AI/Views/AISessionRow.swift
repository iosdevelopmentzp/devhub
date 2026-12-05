import SwiftUI
import DevHubDomain
import DevHubUI

struct AISessionRow: View {
    @Environment(Toaster.self) private var toaster
    @Environment(AppActions.self) private var appActions

    let model: AISessionRowModel
    let toggleFavorite: () -> Void

    private static let iconSide: CGFloat = 32
    private static let iconSpacing: CGFloat = Space.s + 2
    private static let lineSpacing: CGFloat = 3
    private static let actionSpacing: CGFloat = 2

    var body: some View {
        RowContainer { isHovered in
            row(isHovered: isHovered)
        }
    }

    private func row(isHovered: Bool) -> some View {
        HStack(alignment: .top, spacing: Self.iconSpacing) {
            IconTile(systemImage: model.icon, tint: model.iconTint.color, size: Self.iconSide)
                .overlay(alignment: .topTrailing) {
                    if model.isFavorite {
                        favoriteBadge
                    }
                }

            VStack(alignment: .leading, spacing: Self.lineSpacing) {
                Text(model.title)
                    .font(Typo.rowTitle)
                    .lineLimit(2)
                    .hintWhenTruncated(model.title)
                HStack(spacing: Space.s - 2) {
                    Text(model.dateText)
                        .font(Typo.meta)
                        .foregroundStyle(.secondary)
                        .fixedSize()
                    Text(model.folderDisplayPath)
                        .font(Typo.mono)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .copyOnClick(model.folderPath, label: model.folderDisplayPath)
                }
                tags
                if let prompt = model.lastPrompt {
                    Text(prompt)
                        .font(Typo.meta)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .hintWhenTruncated(prompt)
                }
            }

            Spacer(minLength: Space.xs)

            HStack(spacing: Self.actionSpacing) {
                favoriteButton
                    .opacity(model.isFavorite || isHovered ? 1 : 0)
                OverflowMenu {
                    Button("Copy resume command", systemImage: "doc.on.doc") {
                        toaster.copy(model.resumeCommand, label: "Resume command")
                    }
                    Button("Copy session ID", systemImage: "number") {
                        toaster.copy(model.id, label: model.id)
                    }
                    Button("Show folder in Finder", systemImage: "folder") {
                        appActions.openInFinder(path: model.folderPath)
                    }
                    .disabled(model.canShowFolder == false)
                }
                .opacity(isHovered ? 1 : 0)
                Button("Resume", systemImage: "terminal") {
                    appActions.runInTerminal(model.terminalCommand, at: model.folderPath, title: model.terminalTitle)
                }
                .controlSize(.small)
                .fixedSize()
                .disabled(model.canResume == false)
                .hint(model.resumeHint)
            }
        }
    }

    private var favoriteBadge: some View {
        Image(systemName: "star.fill")
            .font(Typo.micro)
            .foregroundStyle(model.favoriteTint.color)
            .padding(2)
            .background(Theme.surface, in: Circle())
            .offset(x: 5, y: -5)
    }

    private var favoriteButton: some View {
        Button(action: toggleFavorite) {
            Image(systemName: model.favoriteIcon)
                .font(Typo.body.weight(.semibold))
                .foregroundStyle(model.favoriteTint.color)
                .frame(width: IconButton.side, height: IconButton.side)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .hint(model.favoriteHint)
    }

    @ViewBuilder
    private var tags: some View {
        FlowLayout(spacing: Space.s) {
            if let badge = model.activityBadge {
                AIActivityBadgeView(badge: badge)
            }
            ModelTag(model: model.providerTag, isPlain: true)
            if let tag = model.branchTag {
                ModelTag(model: tag, isPlain: true)
                    .copyOnClick(tag.text, label: tag.text)
            }
            ForEach(model.statusTags, id: \.self) { tag in
                ModelTag(model: tag)
            }
        }
    }
}

#Preview {
    AISessionRow(model: .preview) {}
        .previewEnvironment()
}
