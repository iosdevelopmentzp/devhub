import SwiftUI
import DevHubDomain
import DevHubUI

struct TicketRow: View {
    @Environment(Toaster.self) private var toaster
    @Environment(AppActions.self) private var appActions

    let model: TicketRowModel
    let onStart: () -> Void
    let onMove: (String) -> Void
    let onOpen: () -> Void
    let onToggleStar: () -> Void
    let onAssignToMe: () -> Void
    let onUnassign: () -> Void
    let onWatch: () -> Void

    var body: some View {
        RowContainer { isHovered in
            HStack(alignment: .top, spacing: Space.s + 2) {
                IconTile(systemImage: model.typeIcon, tint: model.typeTint.color, size: 32)
                    .hint(model.typeHint)
                details
                Spacer(minLength: Space.xs)
                HoverActions(isVisible: isHovered, count: 4, spacing: 2) {
                    buttons
                }
            }
        }
        .onTapGesture(perform: onOpen)
        .contextMenu {
            menu
        }
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: Space.xs + 1) {
            HStack(alignment: .firstTextBaseline, spacing: Space.s - 2) {
                if model.isStarred {
                    Image(systemName: "star.fill")
                        .font(Typo.micro)
                        .foregroundStyle(Tint.yellow.color)
                        .hint("Starred")
                }
                Text(model.key)
                    .font(Typo.mono.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .copyOnClick(model.key, label: model.key)
                Text(model.summary)
                    .font(Typo.rowTitle)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .hintWhenTruncated(model.summary)
            }
            FlowLayout(spacing: Space.s) {
                StatusBadge(model: model.statusTag)
                ForEach(model.attentionTags, id: \.self) { ModelTag(model: $0) }
                ForEach(model.factTags, id: \.self) { ModelTag(model: $0, isPlain: true) }
                if let updated = model.updatedText {
                    Text(updated)
                        .font(Typo.meta)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    @ViewBuilder
    private var buttons: some View {
        if model.isBusy {
            ProgressView()
                .controlSize(.small)
        } else {
            IconButton(systemImage: model.isStarred ? "star.fill" : "star", help: model.starHint, tint: model.isStarred ? Tint.yellow.color : .primary, action: onToggleStar)
            if model.canStart {
                IconButton(systemImage: "play.fill", help: "\(model.startTitle). jira issue move \(model.key)", tint: .blue, action: onStart)
            }
            IconButton(systemImage: "arrow.triangle.branch", help: "Copy the branch name \(model.branchName)") {
                toaster.copy(model.branchName, label: model.branchName)
            }
            IconButton(systemImage: "safari", help: "Open \(model.key) in the browser") {
                appActions.open(model.url)
            }
            .disabled(model.url == nil)
        }
    }

    @ViewBuilder
    private var menu: some View {
        Button("Show Details", systemImage: "text.alignleft", action: onOpen)
        Button(model.starTitle, systemImage: model.isStarred ? "star.slash" : "star", action: onToggleStar)
        Button("Open in Browser", systemImage: "safari") { appActions.open(model.url) }
            .disabled(model.url == nil)
        Divider()
        Button("Copy Key", systemImage: "doc.on.doc") { toaster.copy(model.key, label: model.key) }
        Button("Copy Key and Summary", systemImage: "text.quote") { toaster.copy(model.keyAndSummary, label: model.key) }
        Button("Copy Branch Name", systemImage: "arrow.triangle.branch") { toaster.copy(model.branchName, label: model.branchName) }
        if let url = model.url {
            Button("Copy Link", systemImage: "link") { toaster.copy(url.absoluteString, label: "link") }
        }
        if model.canAssignToMe || model.canUnassign || model.canWatch {
            Divider()
        }
        if model.canAssignToMe {
            Button("Assign to Me", systemImage: "person.crop.circle.badge.checkmark", action: onAssignToMe)
                .disabled(model.isBusy)
        }
        if model.canUnassign {
            Button("Unassign", systemImage: "person.crop.circle.badge.minus", action: onUnassign)
                .disabled(model.isBusy)
        }
        if model.canWatch {
            Button("Watch", systemImage: "eye", action: onWatch)
                .disabled(model.isBusy)
        }
        if model.moveTargets.isEmpty == false {
            Divider()
            if model.canStart {
                Button(model.startTitle, systemImage: "play.fill", action: onStart)
            }
            Menu("Move to") {
                ForEach(model.moveTargets, id: \.self) { status in
                    Button(status) { onMove(status) }
                }
            }
        }
    }
}

#Preview {
    TicketRow(model: .preview, onStart: {}, onMove: { _ in }, onOpen: {}, onToggleStar: {}, onAssignToMe: {}, onUnassign: {}, onWatch: {})
        .previewEnvironment()
}
