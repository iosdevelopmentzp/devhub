import SwiftUI
import DevHubDomain
import DevHubUI

struct TicketDetailsPage: View {
    @Environment(AppActions.self) private var appActions
    @Environment(Toaster.self) private var toaster

    let key: String
    let row: TicketRowModel?
    let details: TicketDetailsModel?
    let detailError: String?
    let actions: [TicketPageActionModel]
    let onClose: () -> Void
    let onRetry: () -> Void
    let onStart: () -> Void
    let onMove: (String) -> Void
    let onToggleStar: () -> Void
    let onAssignToMe: () -> Void
    let onUnassign: () -> Void
    let onWatch: () -> Void
    let onSend: (String) async -> Bool

    @State private var isComposing = false

    static let composerID = "ticket.composer"

    var body: some View {
        VStack(spacing: 0) {
            BackBar("Tickets", action: onClose) {
                Text(key)
                    .font(Typo.mono)
                    .foregroundStyle(.secondary)
                    .copyOnClick(key, label: key)
                OverflowMenu {
                    menu
                }
            }
            .disabled(isComposing)
            Divider()
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: Space.l) {
                        header
                        ActionBar(items: actionItems)
                            .controlSize(.small)
                        content
                    }
                    .padding(.horizontal, Space.gutter)
                    .padding(.vertical, Space.l)
                    .contentColumn(maxWidth: Space.readingMaxWidth)
                }
                .onChange(of: isComposing) { _, isOn in
                    guard isOn else { return }
                    withAnimation(Motion.standard) {
                        proxy.scrollTo(Self.composerID, anchor: .bottom)
                    }
                }
            }
        }
        .background(Theme.surface)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                if let row {
                    Image(systemName: row.typeIcon)
                        .font(Typo.title)
                        .foregroundStyle(row.typeTint.color)
                        .hint(row.typeHint)
                }
                Text(row?.summary ?? key)
                    .font(Typo.display)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let row {
                FlowLayout(spacing: Space.s) {
                    StatusBadge(model: row.statusTag)
                    ForEach(row.attentionTags, id: \.self) { ModelTag(model: $0) }
                    ForEach(row.factTags, id: \.self) { ModelTag(model: $0, isPlain: true) }
                    if let updated = row.updatedText {
                        Text(updated)
                            .font(Typo.meta)
                            .foregroundStyle(.secondary)
                    }
                    if row.isBusy {
                        ProgressView()
                            .controlSize(.small)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if let details {
            TicketDetailsView(model: details)
            TicketCommentsCard(
                comments: details.comments,
                recentComments: details.recentComments,
                earlierCommentsTitle: details.earlierCommentsTitle,
                isBusy: row?.isBusy == true,
                isComposing: $isComposing,
                onSend: onSend
            )
        } else if let detailError {
            HStack(spacing: Space.s) {
                Text(detailError)
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
                Button("Try Again", action: onRetry)
                    .buttonStyle(LinkButtonStyle(.accent))
                    .fixedSize()
            }
        } else {
            HStack(spacing: Space.s) {
                ProgressView()
                    .controlSize(.small)
                Text("Reading \(key)…")
                    .font(Typo.meta)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var actionItems: [ActionItem] {
        actions.map { action in
            ActionItem(action.title, systemImage: action.systemImage, hint: action.hint, priority: action.priority, isDisabled: action.isDisabled) {
                run(action.id)
            }
        }
    }

    @ViewBuilder
    private var menu: some View {
        Button("Copy Key", systemImage: "doc.on.doc") { toaster.copy(key, label: key) }
        if let row {
            Button("Copy Key and Summary", systemImage: "text.quote") { toaster.copy(row.keyAndSummary, label: key) }
            if row.canUnassign {
                Divider()
                Button("Unassign", systemImage: "person.crop.circle.badge.minus", action: onUnassign)
                    .disabled(row.isBusy)
            }
            if row.moveTargets.isEmpty == false {
                Divider()
                Menu("Move to") {
                    ForEach(row.moveTargets, id: \.self) { status in
                        Button(status) { onMove(status) }
                    }
                }
                .disabled(row.isBusy)
            }
        }
    }

    private func run(_ action: TicketPageActionModel.Kind) {
        switch action {
        case .addComment:
            isComposing = true
        case .start:
            onStart()
        case .assignToMe:
            onAssignToMe()
        case .watch:
            onWatch()
        case .star:
            onToggleStar()
        case .copyBranchName:
            guard let row else { return }
            toaster.copy(row.branchName, label: row.branchName)
        case .copyLink:
            guard let url = row?.url else { return }
            toaster.copy(url.absoluteString, label: "link")
        case .openInBrowser:
            appActions.open(row?.url)
        }
    }
}

#Preview {
    TicketDetailsPage(
        key: "ABC-123",
        row: .preview,
        details: .preview,
        detailError: nil,
        actions: TicketPageActionModel.preview,
        onClose: {},
        onRetry: {},
        onStart: {},
        onMove: { _ in },
        onToggleStar: {},
        onAssignToMe: {},
        onUnassign: {},
        onWatch: {},
        onSend: { _ in true }
    )
    .frame(width: 640, height: 760)
    .previewEnvironment()
}
