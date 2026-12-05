import Foundation
import DevHubDomain

struct PullRequestRowThreadsMenu: Equatable {
    var summary: PullRequestSummary
    var entries: [AILaunchMenuEntry]
    var request: AILaunchRequest?
}
