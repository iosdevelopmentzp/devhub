import SwiftUI
import DevHubDomain
import DevHubUI

struct AISessionsToolbar: View {
    @Environment(AISessionsStore.self) private var sessions
    @Environment(ProjectSession.self) private var session
    @Environment(AppActions.self) private var appActions

    let count: Int
    let activityText: String?

    var body: some View {
        ViewThatFits(in: .horizontal) {
            ScreenToolbar {
                filters
                countText
            } trailing: {
                buttons
                filter
            }
            ScreenToolbar {
                countText
            } trailing: {
                filter
            } actions: {
                filters
                Spacer(minLength: Space.s)
                buttons
            }
        }
        .contentColumn()
        .background(Theme.base)
    }

    private var countText: some View {
        Text([CountText.invariant(count, "sessions"), activityText].compactMap { $0 }.joined(separator: " · "))
            .font(Typo.meta)
            .foregroundStyle(.secondary)
            .fixedSize()
    }

    private var filter: some View {
        TabSearchField()
            .toolbarFilterWidth()
    }

    @ViewBuilder
    private var filters: some View {
        @Bindable var sessions = sessions
        SegmentedTabs(
            selection: $sessions.providerFilter,
            items: AISessionsStore.ProviderFilter.allCases.map { SegmentedTabItem(id: $0, title: AISessionsToolbar.title(for: $0)) },
            style: .track
        )
        .fixedSize()
        .hint("Show Copilot CLI sessions, Claude Code sessions or both")
        SegmentedTabs(
            selection: $sessions.scope,
            items: AISessionsStore.Scope.allCases.map { SegmentedTabItem(id: $0, title: $0.rawValue) },
            style: .track
        )
        .fixedSize()
        .hint("This project: sessions started inside the selected project or its worktrees. All: every session.")
    }

    @ViewBuilder
    private var buttons: some View {
        if sessions.isLoading {
            ProgressView()
                .controlSize(.mini)
        }
        newSessionMenu
        IconButton(systemImage: "arrow.clockwise", help: "Read the sessions again") {
            Task { await sessions.refresh() }
        }
    }

    private var newSessionMenu: some View {
        Menu {
            ForEach(AIProvider.allCases, id: \.self) { provider in
                Button("\(AISessionRowMapper.toolTitle(for: provider)) in \(session.selectedProject.name)", systemImage: "sparkles") {
                    appActions.startAISession(provider, at: session.selectedProject.path)
                }
            }
        } label: {
            Label("New", systemImage: "plus")
        }
        .fixedSize()
        .hint("Start a new Claude Code or Copilot CLI session in the project folder, in the terminal from Settings. The session appears in the list after its first prompt")
    }

    private static func title(for filter: AISessionsStore.ProviderFilter) -> String {
        switch filter {
        case .copilot: AISessionRowMapper.title(for: .copilot)
        case .claude: AISessionRowMapper.title(for: .claude)
        case .both: "Both"
        }
    }
}
