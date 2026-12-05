import SwiftUI
import DevHubDomain
import DevHubUI

struct HomeView: View {
    @Environment(ProjectSession.self) private var session
    @Environment(ActivityLog.self) private var activity
    @Environment(WorktreesStore.self) private var worktrees
    @Environment(WorkContext.self) private var context
    @Environment(KeepAwakeStore.self) private var keepAwake
    @Environment(OpenPullRequestsStore.self) private var openPullRequests
    @Environment(CIWatchStore.self) private var ciWatch
    @Environment(CIBranchRunsStore.self) private var ciRuns
    @Environment(SimulatorsStore.self) private var simulators
    @Environment(AppActions.self) private var appActions
    @Environment(AppCrashStore.self) private var appCrash
    @Environment(\.codeHostWords) private var words

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if let notice = appCrash.notice {
                    AppCrashNotice(text: notice, onCopy: { Task { await appCrash.copy() } }, onDismiss: { appCrash.dismiss() })
                }

                ProjectCard(model: projectCard)

                TodayCard(items: todayItems) { appActions.open($0) }

                KeepAwakeCard(
                    model: KeepAwakeCardMapper.model(isActive: keepAwake.isActive, keepsDisplayOn: keepAwake.keepsDisplayOn),
                    toggle: { keepAwake.toggle() },
                    toggleDisplay: { keepAwake.toggleDisplay() }
                )

                ConfigIssuesSection()

                QuickActionsSection()

                ScriptsSection()

                VStack(alignment: .leading, spacing: 8) {
                    SectionHeader("Recent") {
                        HStack(spacing: 10) {
                            Button("Show All (\(activity.events.count))") {
                                appActions.openNotifications()
                            }
                            .buttonStyle(LinkButtonStyle(.accent))
                            .disabled(activity.events.isEmpty)
                            Button("Clear") {
                                activity.clear()
                            }
                            .buttonStyle(LinkButtonStyle(.secondary))
                            .disabled(activity.events.isEmpty)
                        }
                    }
                    PanelCard {
                        if activity.events.isEmpty {
                            Text("Nothing yet")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } else {
                            VStack(spacing: 0) {
                                let rows = activityRows
                                ForEach(rows) { row in
                                    ActivityRow(model: row) {
                                        if let target = row.target {
                                            appActions.open(target)
                                        }
                                    }
                                    if row.id != rows.last?.id {
                                        Divider()
                                            .padding(.vertical, 6)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .padding(14)
        }
    }

    private var projectCard: ProjectCardModel {
        ProjectCardMapper.model(
            for: session.selectedProject,
            checkout: context.worktree,
            checkoutPath: context.checkoutPath,
            label: WorkContextLabelMapper.label(of: context, worktrees: worktrees)
        )
    }

    private var todayItems: [TodayItemModel] {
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

    private var activityRows: [ActivityRowModel] {
        activity.events.prefix(ActivityLog.homeLimit).map { ActivityRowMapper.model(for: $0, words: words) }
    }
}

#Preview {
    HomeView()
        .previewEnvironment()
}
