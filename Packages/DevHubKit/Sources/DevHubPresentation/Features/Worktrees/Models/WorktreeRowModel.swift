import Foundation
import DevHubDomain
import DevHubUI

struct WorktreeRowModel: Identifiable, Equatable {
    let id: Worktree.ID
    var title: String
    var titleCopyValue: String
    var path: String
    var pathCopyLabel: String
    var displayPath: String
    var head: String
    var branch: String?
    var lastCommit: String?
    var lastActivityText: String?
    var commitLine: String?
    var icon: String
    var iconHint: String
    var iconTint: Tint
    var isHighlighted: Bool
    var status: TagModel
    var attentionTags: [TagModel]
    var facts: [TagModel]
    var isBootstrapping: Bool
    var bootstrapTag: TagModel?
    var canRunBootstrap: Bool
    var bootstrapTitle: String
    var bootstrapRunningText: String
    var isBusy: Bool
    var isBuildSource: Bool
    var canMakeActive: Bool
    var canBuildAndRun: Bool
    var canOpen: Bool
    var canUseAsBuildSource: Bool
    var buildSourceIDToUse: Worktree.ID?
    var buildAndRunTint: Tint
    var deleteTint: Tint
    var canDelete: Bool
    var deleteTitle: String
    var deleteWarnings: [String]
    var defaultDeleteBranch: Bool
    var derivedDataLabel: String
    var canDeleteDerivedData: Bool
    var deleteBranchLabel: String?
    var configActions: [ConfigActionItemModel]

    static let preview = WorktreeRowModel(
        id: "/Users/dev/Projects/ExampleApp/.worktrees/ABC-2600-newFeature",
        title: "ABC-2600-newFeature",
        titleCopyValue: "ABC-2600-newFeature",
        path: "/Users/dev/Projects/ExampleApp/.worktrees/ABC-2600-newFeature",
        pathCopyLabel: "~/Projects/ExampleApp/.worktrees/ABC-2600-newFeature",
        displayPath: ".worktrees/ABC-2600-newFeature",
        head: "a1b2c3d",
        branch: "ABC-2600-newFeature",
        lastCommit: "Add the new feature screen",
        lastActivityText: "2 hr. ago",
        commitLine: "2 hr. ago · Add the new feature screen",
        icon: "sparkles",
        iconHint: "Claude Code agent worktree",
        iconTint: .orange,
        isHighlighted: false,
        status: TagModel("3 changed", tint: .orange, systemImage: "pencil"),
        attentionTags: [TagModel("remote branch deleted", tint: .purple, systemImage: "icloud.slash")],
        facts: [
            TagModel("↑2", hint: "Commits ahead / behind origin/ABC-2600-newFeature"),
            TagModel("1.2 GB", systemImage: "internaldrive", hint: "DerivedData of this checkout")
        ],
        isBootstrapping: false,
        bootstrapTag: TagModel(
            "needs bootstrap",
            tint: .orange,
            systemImage: "wrench.and.screwdriver",
            hint: "Pods is missing in this worktree. Click to run scripts/bootstrap.sh."
        ),
        canRunBootstrap: true,
        bootstrapTitle: "Run scripts/bootstrap.sh",
        bootstrapRunningText: "Running scripts/bootstrap.sh…",
        isBusy: false,
        isBuildSource: false,
        canMakeActive: true,
        canBuildAndRun: true,
        canOpen: true,
        canUseAsBuildSource: true,
        buildSourceIDToUse: "/Users/dev/Projects/ExampleApp/.worktrees/ABC-2600-newFeature",
        buildAndRunTint: .green,
        deleteTint: .red,
        canDelete: true,
        deleteTitle: "Delete worktree ABC-2600-newFeature?",
        deleteWarnings: ["3 uncommitted changes will be lost (git worktree remove --force)."],
        defaultDeleteBranch: false,
        derivedDataLabel: "Delete DerivedData (1.2 GB)",
        canDeleteDerivedData: true,
        deleteBranchLabel: "Delete branch ABC-2600-newFeature",
        configActions: [.preview]
    )
}
