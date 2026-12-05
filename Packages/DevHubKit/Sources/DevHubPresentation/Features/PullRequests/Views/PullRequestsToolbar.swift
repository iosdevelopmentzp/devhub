import SwiftUI
import DevHubDomain
import DevHubUI

struct PullRequestsToolbar: View {
    @Environment(PullRequestsStore.self) private var pullRequests
    @Environment(WorkContext.self) private var context
    @Environment(AppActions.self) private var appActions
    @Environment(\.codeHostWords) private var words

    let count: Int
    let fit: PullRequestsToolbarFit

    var body: some View {
        Group {
            if fit.hasActionRow {
                ScreenToolbar {
                    leading
                } trailing: {
                    trailing
                } actions: {
                    newButton
                }
            } else {
                ScreenToolbar {
                    leading
                } trailing: {
                    trailing
                    newButton
                }
            }
        }
    }

    @ViewBuilder
    private var leading: some View {
        @Bindable var pullRequests = pullRequests
        SegmentedTabs(
            selection: $pullRequests.scope,
            items: PullRequestScope.allCases.map { SegmentedTabItem(id: $0, title: $0.title) },
            style: .track
        )
        .fixedSize()
        .hint("Mine: you opened them. To review: open, not draft, by other people, not approved by you. Assigned: assigned to you. All: every \(words.request) of the project.")
        Menu {
            Picker("State", selection: $pullRequests.stateFilter) {
                ForEach(PullRequestStateFilter.allCases, id: \.self) { state in
                    Text(state.title).tag(state)
                }
            }
            .pickerStyle(.inline)
            .labelsHidden()
        } label: {
            Text(pullRequests.query.state.title)
        }
        .fixedSize()
        .disabled(pullRequests.scope == .reviewing)
        .hint(pullRequests.scope == .reviewing ? "To review shows only open \(words.requests)" : "Show open, merged, closed or all \(words.requests)")
        PullRequestsFilterMenu(showsLabel: fit.showsMenuLabels)
        PullRequestsToolbarViewMenu(showsLabel: fit.showsMenuLabels)
    }

    @ViewBuilder
    private var trailing: some View {
        CountBadge(count)
            .hint(CountText.invariant(count, words.requests))
        TabSearchField()
        IconButton(systemImage: "arrow.clockwise", help: "Read the \(words.requests) again") {
            Task { await pullRequests.refresh() }
        }
    }

    private var newButton: some View {
        Button {
            guard let branch = context.currentBranch else { return }
            appActions.startPullRequest(branch: branch, origin: .pullRequests)
        } label: {
            Label("New…", systemImage: "plus")
        }
        .fixedSize()
        .disabled(context.currentBranch == nil)
        .hint("New \(words.request) from the branch of the active checkout\(context.currentBranch.map { ": \($0)" } ?? "")")
    }
}

#Preview {
    VStack(spacing: 0) {
        ForEach([900.0, 720, 640], id: \.self) { width in
            PullRequestsToolbar(count: 4, fit: .fit(forWidth: width))
                .frame(width: width)
        }
    }
    .previewEnvironment()
}
