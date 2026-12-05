import SwiftUI
import DevHubDomain
import DevHubUI

struct ScriptCard<Details: View>: View {
    @Environment(\.copyToPasteboard) private var copyToPasteboard

    let model: ScriptRowModel
    let onRun: () -> Void
    let onStop: () -> Void
    let onEdit: (String) -> Void
    let onReveal: (String) -> Void
    let ordering: ScriptRowOrdering?
    @ViewBuilder let details: () -> Details

    @State private var isHovered = false

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            header
            Text(model.subtitle.isEmpty ? " " : model.subtitle)
                .font(Typo.meta)
                .foregroundStyle(.secondary)
                .lineLimit(2, reservesSpace: true)
                .hintWhenTruncated(model.subtitle)
            footer
            details()
        }
        .padding(Space.m)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(CardBackground())
        .contentShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .onHover { isHovered = $0 }
        .contextMenu {
            menuItems
        }
    }

    private var header: some View {
        HStack(alignment: .top, spacing: Space.s) {
            IconTile(systemImage: model.icon, tint: model.iconTint.color, size: 32)
            VStack(alignment: .leading, spacing: Space.xs) {
                Text(model.title)
                    .font(Typo.rowTitle)
                    .lineLimit(2)
                    .hintWhenTruncated(model.title)
                FlowLayout(spacing: Space.xs, lineSpacing: Space.xs) {
                    if model.isAI {
                        AILaunchMark(isPulsing: false, isMuted: model.isRunnable == false, font: Typo.meta)
                            .hint(ScriptRowMapper.aiMarkHint)
                    }
                    ForEach(model.tags, id: \.self) { tag in
                        ModelTag(model: tag)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            cornerActions
        }
    }

    private var cornerActions: some View {
        HStack(spacing: Space.xs / 2) {
            if let ordering {
                IconButton(
                    systemImage: model.isFavorite ? "star.fill" : "star",
                    help: model.isFavorite ? "Remove from favorites" : "Add to favorites: favorites stay at the top",
                    tint: model.isFavorite ? .yellow : .secondary,
                    action: ordering.onToggleFavorite
                )
                .opacity(isHovered || model.isFavorite ? 1 : 0)
            }
            OverflowMenu {
                menuItems
            }
            .opacity(isHovered ? 1 : 0)
        }
    }

    private var footer: some View {
        HStack(spacing: Space.xs) {
            Text(model.fileName)
                .font(Typo.mono)
                .lineLimit(1)
                .truncationMode(.middle)
                .hintWhenTruncated(model.footerText)
            Text("· \(model.lastRunText)")
                .font(Typo.meta)
                .lineLimit(1)
                .fixedSize()
            if let blocked = model.blockedTag {
                ModelTag(model: blocked)
                    .copyOnClick(model.chmodCommand, label: "chmod command")
            }
            Spacer(minLength: Space.s)
            runControl
        }
        .foregroundStyle(.secondary)
    }

    @ViewBuilder
    private var runControl: some View {
        Group {
            if model.isRunning {
                HStack(spacing: Space.xs) {
                    ProgressView()
                        .controlSize(.small)
                    IconButton(systemImage: "stop.fill", help: "Stop the script", tint: .red, action: onStop)
                }
            } else {
                Button("Run", systemImage: "play.fill", action: onRun)
                    .buttonStyle(.bordered)
                    .disabled(model.isRunnable == false)
                    .fixedSize()
            }
        }
        .controlSize(.small)
    }

    @ViewBuilder
    private var menuItems: some View {
        if let ordering {
            Button(model.isFavorite ? "Remove from Favorites" : "Add to Favorites", systemImage: model.isFavorite ? "star.slash" : "star", action: ordering.onToggleFavorite)
            if let onMoveUp = ordering.onMoveUp {
                Button("Move Up", systemImage: "arrow.up", action: onMoveUp)
            }
            if let onMoveDown = ordering.onMoveDown {
                Button("Move Down", systemImage: "arrow.down", action: onMoveDown)
            }
            Divider()
        }
        if let path = model.scriptPath {
            Button(model.editTitle, systemImage: "pencil") {
                onEdit(path)
            }
            Button("Reveal in Finder", systemImage: "folder") {
                onReveal(path)
            }
        }
        if model.isRunnable == false {
            Button("Copy chmod Command", systemImage: "doc.on.doc") {
                copyToPasteboard(model.chmodCommand, "chmod command")
            }
        }
    }
}

#Preview {
    ScriptCard(model: .preview, onRun: {}, onStop: {}, onEdit: { _ in }, onReveal: { _ in }, ordering: ScriptRowOrdering(onToggleFavorite: {}, onMoveUp: nil, onMoveDown: {})) {
        EmptyView()
    }
    .frame(width: 340)
    .padding()
    .previewEnvironment()
}
