import Foundation
import DevHubDomain
import DevHubUI

struct HomeSummaryModel: Equatable {
    var name: String
    var path: String
    var pathText: String
    var checkoutIcon: String
    var checkoutTint: Tint
    var checkoutHint: String
    var finderHint: String
    var xcodeHint: String
    var terminalHint: String
    var hostHint: String
    var launchRequest: AILaunchRequest

    static let preview = HomeSummaryMapper.model(
        projectName: "Example App",
        checkoutPath: "/Users/alex/Projects/example-app/.worktrees/ABC-123",
        branch: "feature/ABC-123-short-title",
        label: WorkContextLabel(
            name: "ABC-123",
            icon: WorkContextLabelMapper.worktreeIcon,
            tint: .orange,
            isWorktree: true,
            target: "worktree ABC-123",
            sentence: "worktree ABC-123",
            hint: "Worktree: ~/Projects/example-app/.worktrees/ABC-123"
        ),
        words: .gitHub
    )
}
