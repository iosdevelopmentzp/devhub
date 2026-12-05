import Foundation
import DevHubDomain
import DevHubUI

struct PaletteSources {
    var tabs: [TabItem]
    var actions: [CatalogAction]
    var simulators: [Simulator]
    var targetID: Simulator.ID?
    var branches: [String]
    var currentBranch: String?
    var activePath: String
    var contextTarget: String
    var worktrees: [Worktree]
    var pullRequests: [PullRequestSummary]
    var sessions: [AISession]
    var favoriteSessionIDs: Set<AISession.ID>
    var isKeepAwakeOn: Bool
    var keepsDisplayOn: Bool
    var projects: [Project]
    var selectedProjectID: Project.ID
    var requestNumber: (Int) -> String
}
