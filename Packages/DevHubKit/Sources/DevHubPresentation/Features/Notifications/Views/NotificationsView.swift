import SwiftUI
import DevHubDomain
import DevHubUI

struct NotificationsView: View {
    @Environment(ActivityLog.self) private var activity
    @Environment(InboxStore.self) private var inbox
    @Environment(ProjectSession.self) private var session
    @Environment(AppActions.self) private var appActions
    @Environment(\.codeHostWords) private var words
    @State private var filter: NotificationFilter = .all

    private static let dividerInset: CGFloat = 56

    var body: some View {
        VStack(spacing: 0) {
            if inbox.pane == .inbox {
                let rows = inboxRows
                toolbar(count: NotificationListMapper.countText(visible: rows.count, total: inbox.items.count, noun: "item"))
                Divider()
                inboxList(rows)
            } else {
                let sections = self.sections
                toolbar(count: NotificationListMapper.countText(visible: sections.reduce(0) { $0 + $1.rows.count }, total: activity.events.count))
                Divider()
                eventList(sections)
            }
        }
        .background(Theme.surface)
        .onAppear {
            activity.markSeen()
        }
        .task(id: inbox.pane) {
            guard inbox.pane == .inbox else { return }
            await inbox.refreshIfStale()
        }
    }

    private func toolbar(count: String) -> some View {
        ScreenToolbar {
            panePicker
            Text(count)
                .font(Typo.meta)
                .foregroundStyle(.secondary)
                .fixedSize()
        } trailing: {
            TabSearchField()
                .toolbarFilterWidth()
            if inbox.pane == .inbox {
                inboxActions
            } else {
                eventActions
            }
        }
        .contentColumn()
        .background(Theme.base)
    }

    private var panePicker: some View {
        SegmentedTabs(
            selection: Binding(get: { inbox.pane }, set: { inbox.show($0) }),
            items: [
                SegmentedTabItem(id: NotificationsPane.events, title: "Events"),
                SegmentedTabItem(id: NotificationsPane.inbox, title: "Inbox", badge: inbox.unreadCount > 0 ? "\(inbox.unreadCount)" : nil)
            ],
            style: .track
        )
        .fixedSize()
        .hint("Events: what DevHub did and noticed. Inbox: mentions, review requests, assignments and comments for you on \(words.name)")
    }

    private var eventActions: some View {
        HStack(spacing: Space.s) {
            filterMenu
            Button("Clear") {
                activity.clear()
            }
            .buttonStyle(LinkButtonStyle(.secondary))
            .fixedSize()
            .disabled(activity.events.isEmpty)
        }
    }

    private var inboxActions: some View {
        HStack(spacing: Space.s) {
            Button("Mark All as Done") {
                inbox.markAllDone()
            }
            .buttonStyle(LinkButtonStyle(.secondary))
            .fixedSize()
            .disabled(inbox.items.isEmpty)
            IconButton(systemImage: "arrow.clockwise", help: "Read the Inbox again") {
                Task { await inbox.refresh() }
            }
            .disabled(inbox.isLoading)
        }
    }

    private func eventList(_ sections: [NotificationSectionModel]) -> some View {
        ListState(
            failure: nil,
            isLoading: false,
            loadingTitle: "",
            empty: emptyMessage,
            noResultsFor: noResultsText(isEmpty: sections.isEmpty)
        ) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(sections) { section in
                        ListSectionHeader(section.title)
                        ForEach(section.rows) { row in
                            NotificationEventRow(model: row) {
                                if let target = row.target {
                                    appActions.open(target)
                                }
                            }
                            if row.id != section.rows.last?.id {
                                Divider()
                                    .padding(.leading, Self.dividerInset)
                            }
                        }
                    }
                }
                .contentColumn()
                .padding(.bottom, Space.s)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func inboxList(_ rows: [InboxRowModel]) -> some View {
        ListState(
            failure: inbox.error.map { error in
                ListMessage.failure("Cannot read the Inbox of \(words.name)", description: error) {
                    Task { await inbox.refresh() }
                }
            },
            isLoading: inbox.isLoading && inbox.items.isEmpty,
            loadingTitle: "Reading the Inbox of \(words.name)…",
            empty: inboxEmptyMessage,
            noResultsFor: inboxNoResultsText(isEmpty: rows.isEmpty)
        ) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(rows) { row in
                        InboxRow(model: row) {
                            inbox.markDone(row.id)
                        }
                        if row.id != rows.last?.id {
                            Divider()
                                .padding(.leading, Self.dividerInset)
                        }
                    }
                }
                .contentColumn()
                .padding(.bottom, Space.s)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var sections: [NotificationSectionModel] {
        NotificationListMapper.sections(events: activity.events, filter: filter, query: session.searchText, words: words, now: .now, calendar: .current)
    }

    private var inboxRows: [InboxRowModel] {
        InboxRowMapper.models(for: inbox.items, busyIDs: inbox.busyIDs, query: session.searchText, words: words)
    }

    private var emptyMessage: ListMessage? {
        guard activity.events.isEmpty else { return nil }
        return ListMessage("No events yet", systemImage: "bell", description: "Builds, test runs, \(words.request) changes and script notifications of the last \(ActivityRetentionPolicy.days) days appear here.")
    }

    private var inboxEmptyMessage: ListMessage? {
        guard inbox.items.isEmpty, inbox.error == nil else { return nil }
        return ListMessage("Inbox is empty", systemImage: "tray", description: "Mentions, review requests, assignments and comments for you on \(words.name) appear here, for this repository.")
    }

    private func noResultsText(isEmpty: Bool) -> String? {
        guard activity.events.isEmpty == false, isEmpty else { return nil }
        let trimmed = session.searchText.trimmingCharacters(in: .whitespaces)
        return trimmed.isEmpty ? NotificationKindText.filterTitle(for: filter, words: words) : trimmed
    }

    private func inboxNoResultsText(isEmpty: Bool) -> String? {
        guard inbox.items.isEmpty == false, isEmpty else { return nil }
        return session.searchText.trimmingCharacters(in: .whitespaces)
    }

    private var filterMenu: some View {
        Menu {
            Picker("Show", selection: $filter) {
                Text("All").tag(NotificationFilter.all)
                ForEach(NotificationKind.allCases, id: \.self) { kind in
                    Text(NotificationKindText.title(for: kind, words: words)).tag(NotificationFilter.kind(kind))
                }
                Text("Other events").tag(NotificationFilter.other)
            }
            .pickerStyle(.inline)
        } label: {
            Image(systemName: filter == .all ? "line.3.horizontal.decrease.circle" : "line.3.horizontal.decrease.circle.fill")
                .font(Typo.label.weight(.medium))
                .foregroundStyle(filter == .all ? Color.secondary : Color.accentColor)
                .frame(width: IconButton.side, height: IconButton.side)
                .contentShape(Rectangle())
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
        .hint(filter == .all ? "Filter by kind" : "Showing \(NotificationKindText.filterTitle(for: filter, words: words)). Click to change the filter")
    }
}

#Preview {
    NotificationsView()
        .previewEnvironment()
}
