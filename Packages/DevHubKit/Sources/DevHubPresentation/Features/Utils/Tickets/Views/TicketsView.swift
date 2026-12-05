import SwiftUI
import DevHubDomain
import DevHubUI

struct TicketsView: View {
    @Environment(ProjectSession.self) private var session
    @Environment(TicketsStore.self) private var tickets
    @Environment(\.panelOpenCount) private var openCount

    var body: some View {
        Group {
            if tickets.isEnabled {
                ZStack {
                    listLayer
                        .opacity(isPageOpen ? 0 : 1)
                        .allowsHitTesting(isPageOpen == false)
                        .disabled(isPageOpen)
                        .accessibilityHidden(isPageOpen)
                    if let key = tickets.openKey {
                        page(for: key)
                            .id(key)
                            .transition(.move(edge: .trailing).combined(with: .opacity))
                            .zIndex(1)
                    }
                }
            } else {
                ListState(failure: nil, isLoading: false, loadingTitle: "", empty: ListMessage(TrackerText.noTrackerTitle, systemImage: "ticket", description: TrackerText.noTrackerDescription), noResultsFor: nil) {
                    EmptyView()
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.surface)
        .task(id: openCount) {
            await tickets.refresh()
        }
    }

    private var isPageOpen: Bool {
        tickets.openKey != nil
    }

    private var tool: TrackerToolModel {
        TrackerToolMapper.model(for: tickets.toolState, isChecking: tickets.isLoading)
    }

    private var listLayer: some View {
        let tool = tool
        return VStack(spacing: 0) {
            toolbar(tool: tool)
            Divider()
            if tool.showsChip == false {
                TrackerToolCard(model: tool) {
                    Task { await tickets.reload() }
                }
                .padding(.horizontal, Space.gutter)
                .padding(.vertical, Space.s + 2)
            }
            if let error = tickets.error, tickets.issues.isEmpty == false {
                NoticeBar(TicketsText.staleNotice(error), actionTitle: "Retry") {
                    Task { await tickets.reload() }
                }
            }
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func toolbar(tool: TrackerToolModel) -> some View {
        @Bindable var tickets = tickets
        return ScreenToolbar {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Space.s) {
                    count
                    toolChip(tool)
                    readText
                }
                HStack(spacing: Space.s) {
                    count
                    toolChip(tool)
                }
                count
            }
        } trailing: {
            TabSearchField()
            TicketViewMenu()
            if tickets.isLoading {
                ProgressView()
                    .controlSize(.small)
                    .frame(width: IconButton.side, height: IconButton.side)
            } else {
                IconButton(systemImage: "arrow.clockwise", help: "Read the tickets again and check jira") {
                    Task { await tickets.reload() }
                }
            }
        } actions: {
            SegmentedTabs(
                selection: $tickets.scope,
                items: IssueScope.allCases.map { SegmentedTabItem(id: $0, title: TicketsText.title(for: $0)) },
                style: .track
            )
            .hint(TicketsText.scopeHint)
        }
    }

    @ViewBuilder
    private func toolChip(_ tool: TrackerToolModel) -> some View {
        if tool.showsChip {
            StatusBadge(model: tool.chipTag, isLive: tool.isWorking)
        }
    }

    @ViewBuilder
    private var readText: some View {
        if let read = TicketsText.readText(tickets.readAt) {
            Text(read)
                .font(Typo.meta)
                .foregroundStyle(.tertiary)
                .lineLimit(1)
                .fixedSize()
                .hint("When the list was last read from Jira. The list is kept between launches and read again on every open.")
        }
    }

    private var count: some View {
        Text(countText)
            .font(Typo.meta)
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .fixedSize()
    }

    private var countText: String {
        let total = tickets.issues.count
        let shown = visible.count
        guard shown != total else { return CountText.invariant(total, "tickets") }
        return "\(shown) of \(CountText.invariant(total, "tickets"))"
    }

    private var visible: [TrackerIssue] {
        tickets.issues.filter { tickets.isShown($0) && session.matchesSearch($0.key, $0.summary, $0.status, $0.assignee ?? "", $0.type, $0.labels.joined(separator: " ")) }
    }

    private var content: some View {
        let visible = visible
        let now = Date.now
        return ListState(
            failure: tickets.issues.isEmpty ? tickets.error.map { ListMessage.failure(TicketsText.readFailureTitle, description: $0) { Task { await tickets.reload() } } } : nil,
            isLoading: tickets.issues.isEmpty && tickets.isLoading,
            loadingTitle: "Reading tickets…",
            empty: emptyMessage(visible: visible),
            noResultsFor: visible.isEmpty && tickets.issues.isEmpty == false && session.searchText.isEmpty == false ? session.searchText : nil
        ) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(TicketSectionMapper.sections(for: visible, grouping: tickets.grouping, starred: tickets.pinnedKeys)) { section in
                        ListSectionHeader(section.title, detail: "\(section.issues.count)")
                        ForEach(section.issues) { issue in
                            row(for: issue, now: now)
                            Divider()
                                .padding(.leading, 56)
                        }
                    }
                    if tickets.canLoadMore {
                        Button(TicketsText.loadMoreTitle) { tickets.loadMore() }
                            .buttonStyle(LinkButtonStyle(.accent))
                            .fixedSize()
                            .hint(TicketsText.loadMoreHint)
                            .padding(.horizontal, Space.gutter)
                            .padding(.vertical, Space.s + 2)
                    }
                }
                .padding(.bottom, Space.s)
            }
        }
    }

    private func rowModel(for issue: TrackerIssue, now: Date) -> TicketRowModel {
        TicketRowMapper.model(
            for: issue,
            settings: tickets.settings,
            isBusy: tickets.busyKeys.contains(issue.key),
            isStarred: tickets.isStarred(issue.key),
            canAssignToMe: tickets.canAssignToMe,
            canWatch: tickets.canWatch,
            now: now
        )
    }

    private func row(for issue: TrackerIssue, now: Date) -> some View {
        TicketRow(
            model: rowModel(for: issue, now: now),
            onStart: { tickets.start(issue.key) },
            onMove: { tickets.move(issue.key, to: $0) },
            onOpen: { open(issue.key) },
            onToggleStar: { tickets.toggleStar(issue.key) },
            onAssignToMe: { tickets.assignToMe(issue.key) },
            onUnassign: { tickets.unassign(issue.key) },
            onWatch: { tickets.watch(issue.key) }
        )
    }

    private func page(for key: String) -> some View {
        let now = Date.now
        let issue = tickets.openIssue
        let row = issue.map { rowModel(for: $0, now: now) }
        let details = tickets.details[key].map { TicketDetailsMapper.model(for: $0, ticketURL: issue?.url, now: now) }
        return TicketDetailsPage(
            key: key,
            row: row,
            details: details,
            detailError: tickets.detailErrors[key],
            actions: TicketPageActionMapper.actions(row: row, isWatching: details?.isWatching == true),
            onClose: close,
            onRetry: { Task { await tickets.loadDetails(key) } },
            onStart: { tickets.start(key) },
            onMove: { tickets.move(key, to: $0) },
            onToggleStar: { tickets.toggleStar(key) },
            onAssignToMe: { tickets.assignToMe(key) },
            onUnassign: { tickets.unassign(key) },
            onWatch: { tickets.watch(key) },
            onSend: { await tickets.comment(key, text: $0) }
        )
    }

    private func open(_ key: String) {
        withAnimation(Motion.standard) {
            tickets.openDetails(key)
        }
    }

    private func close() {
        withAnimation(Motion.standard) {
            tickets.closeDetails()
        }
    }

    private func emptyMessage(visible: [TrackerIssue]) -> ListMessage? {
        if tickets.issues.isEmpty && tickets.isReady {
            return ListMessage(TicketsText.emptyTitle(for: tickets.scope, includesDone: tickets.includesDone), systemImage: tickets.scope == .starred ? "star" : "ticket", description: TicketsText.emptyDescription(for: tickets.scope))
        }
        if visible.isEmpty && tickets.issues.isEmpty == false && session.searchText.isEmpty {
            return ListMessage("Every ticket is hidden by the type filter", systemImage: "line.3.horizontal.decrease.circle", description: "Choose the types to show in the view menu.", actionTitle: "Show All Types") {
                tickets.hiddenTypes = []
            }
        }
        return nil
    }
}

#Preview {
    TicketsView()
        .previewEnvironment()
}
