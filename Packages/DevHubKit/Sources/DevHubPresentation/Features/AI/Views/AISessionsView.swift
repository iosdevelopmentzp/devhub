import SwiftUI
import DevHubDomain
import DevHubUI

struct AISessionsView: View {
    @Environment(ProjectSession.self) private var session
    @Environment(AISessionsStore.self) private var sessions
    @Environment(\.panelOpenCount) private var openCount

    private static let dividerInset: CGFloat = 56

    var body: some View {
        let list = sessions.list
        VStack(spacing: 0) {
            AISessionsToolbar(count: list.visibleCount, activityText: list.activityText)
            Divider()
            content(list)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Theme.surface)
        .task(id: openCount) {
            await sessions.refresh()
        }
    }

    private func content(_ list: AIActivitySessionList) -> some View {
        ListState(
            failure: nil,
            isLoading: sessions.hasLoaded == false,
            loadingTitle: "Reading AI sessions…",
            empty: list.scopedCount == 0 ? emptyMessage : nil,
            noResultsFor: list.visibleCount == 0 ? session.searchText : nil
        ) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(list.sections) { section in
                        ListSectionHeader(section.title, systemImage: section.systemImage, iconTint: section.iconTint.color, detail: section.detail)
                        ForEach(section.rows) { row in
                            AISessionRow(model: row) {
                                sessions.toggleFavorite(row.id)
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
    }

    private var emptyMessage: ListMessage {
        ListMessage(
            "No AI sessions",
            systemImage: "bubble.left.and.text.bubble.right",
            description: sessions.scope == .project
                ? "No sessions were started inside \(session.selectedProject.name). Switch to All to see every session."
                : "No Copilot CLI sessions in ~/.copilot/session-state and no Claude Code sessions in ~/.claude/projects."
        )
    }
}

#Preview {
    AISessionsView()
        .previewEnvironment()
}
