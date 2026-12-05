import Foundation
import DevHubUI

struct PullRequestStatusColumnModel: Equatable {
    var checks: PullRequestStatusCell<PullRequestStatusRing>
    var review: PullRequestStatusCell<PullRequestStatusMark>
    var conversation: PullRequestStatusCell<PullRequestStatusConversation>
    var ageText: String?
    var ageHint: String?

    static let preview = PullRequestStatusColumnModel(
        checks: .loaded(PullRequestStatusRing(fraction: 0.6, tint: .blue, systemImage: "arrow.triangle.2.circlepath", isLive: true, hint: "6 of 10 jobs passed. Pipeline is running. Click to open it.")),
        review: .loaded(PullRequestStatusMark(systemImage: "checkmark.seal.fill", tint: .green, hint: "Approved by alex")),
        conversation: .loaded(PullRequestStatusConversation(commentCount: 12, openThreadCount: 3, openText: "3 open", hint: "12 comments, 3 of 5 threads open")),
        ageText: "12m",
        ageHint: "updated 12 min ago, opened 5 days ago"
    )

    static let loadingPreview = PullRequestStatusColumnModel(
        checks: .loading(hint: "GitLab has not sent the pipeline yet"),
        review: .loading(hint: "GitLab is still checking this merge request"),
        conversation: .failed(reason: "Cannot read the threads"),
        ageText: "3d",
        ageHint: nil
    )
}
