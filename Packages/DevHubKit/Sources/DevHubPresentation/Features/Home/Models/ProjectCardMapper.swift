import Foundation
import DevHubDomain
import DevHubUI

enum ProjectCardMapper {

    static func model(for project: Project, checkout: Worktree?, checkoutPath: String, label: WorkContextLabel) -> ProjectCardModel {
        ProjectCardModel(
            name: project.name,
            path: checkoutPath,
            worktreeTag: label.isWorktree ? TagModel("worktree", tint: .orange, systemImage: label.icon, hint: "\(label.hint). Finder, Xcode, Terminal and the scripts open this worktree.") : nil,
            branchTag: TagModel(checkout?.displayName ?? "—", tint: .blue, systemImage: "arrow.triangle.branch"),
            statusTags: statusTags(for: checkout)
        )
    }

    private static func statusTags(for checkout: Worktree?) -> [TagModel] {
        let changedFiles = checkout?.changedFiles ?? 0
        let ahead = checkout?.ahead ?? 0
        let behind = checkout?.behind ?? 0
        var tags: [TagModel] = []
        if changedFiles == 0 {
            tags.append(TagModel("clean", tint: .green, systemImage: "checkmark"))
        } else {
            tags.append(TagModel("\(changedFiles) changed", tint: .orange, systemImage: "pencil"))
        }
        if ahead > 0 {
            tags.append(TagModel(SyncText.ahead(ahead)))
        }
        if behind > 0 {
            tags.append(TagModel(SyncText.behind(behind), tint: .red))
        }
        return tags
    }
}
