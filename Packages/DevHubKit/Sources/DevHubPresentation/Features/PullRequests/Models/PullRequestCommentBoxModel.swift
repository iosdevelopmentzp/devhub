import Foundation
import DevHubDomain
import DevHubUI

struct PullRequestCommentBoxModel: Equatable {
    var requestID: PullRequestSummary.ID
    var draft: String
    var placeholder: String
    var isBusy: Bool
    var canRequestChanges: Bool
    var requestChangesHint: String
    var avatarName: String?

    func canSend(_ text: String) -> Bool {
        isBusy == false && text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
    }

    static let preview = PullRequestCommentBoxModel(
        requestID: 12,
        draft: "",
        placeholder: "Comment on #12…",
        isBusy: false,
        canRequestChanges: true,
        requestChangesHint: "Send the comment as a review that asks for changes before #12 can merge",
        avatarName: "alex"
    )
}
