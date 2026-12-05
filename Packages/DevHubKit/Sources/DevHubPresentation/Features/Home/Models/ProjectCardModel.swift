import Foundation
import DevHubDomain
import DevHubUI

struct ProjectCardModel: Equatable {
    var name: String
    var path: String
    var worktreeTag: TagModel?
    var branchTag: TagModel
    var statusTags: [TagModel]

    static let preview = ProjectCardModel(
        name: "ExampleApp",
        path: "/Users/dev/Projects/ExampleApp/.worktrees/ABC-2501",
        worktreeTag: TagModel("worktree", tint: .orange, systemImage: WorkContextLabelMapper.worktreeIcon, hint: "Worktree: ~/Projects/ExampleApp/.worktrees/ABC-2501"),
        branchTag: TagModel("feature/ABC-2501", tint: .blue, systemImage: "arrow.triangle.branch"),
        statusTags: [
            TagModel("3 changed", tint: .orange, systemImage: "pencil"),
            TagModel("↑2"),
            TagModel("↓1", tint: .red)
        ]
    )
}
