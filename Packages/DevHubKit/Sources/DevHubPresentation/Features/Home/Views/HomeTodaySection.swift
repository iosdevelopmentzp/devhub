import SwiftUI
import DevHubDomain
import DevHubUI

struct HomeTodaySection: View {
    @Environment(WorktreesStore.self) private var worktrees
    @Environment(OpenPullRequestsStore.self) private var openPullRequests
    @Environment(CIWatchStore.self) private var ciWatch
    @Environment(CIBranchRunsStore.self) private var ciRuns
    @Environment(SimulatorsStore.self) private var simulators
    @Environment(AppActions.self) private var appActions
    @Environment(\.codeHostWords) private var words

    var body: some View {
        TodayCard(items: items) { appActions.open($0) }
    }

    private var items: [TodayItemModel] {
        TodayCardMapper.items(
            reviewCount: openPullRequests.reviewCount,
            openRequests: openPullRequests.requests,
            username: openPullRequests.username,
            onHold: ciWatch.onHoldJobNames,
            baseBranchFailure: ciRuns.baseFailure,
            worktrees: worktrees.worktrees,
            simulators: simulators.all,
            words: words
        )
    }
}

#Preview {
    HomeTodaySection()
        .padding(Space.gutter)
        .previewEnvironment()
}
