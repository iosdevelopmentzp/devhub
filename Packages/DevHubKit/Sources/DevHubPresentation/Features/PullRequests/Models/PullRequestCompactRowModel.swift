import Foundation
import DevHubDomain
import DevHubUI

struct PullRequestCompactRowModel: Identifiable, Equatable {
    let id: PullRequestSummary.ID
    var reference: String
    var title: String
    var isNew: Bool
    var avatarName: String
    var stateTag: TagModel?
    var signals: [TagModel]
    var author: String
    var authorTint: Tint?
    var status: PullRequestStatusColumnModel
    var pipelineURL: URL?
    var webURL: URL?
    var linkText: String

    static let preview = PullRequestCompactRowModel(
        id: 1842,
        reference: "!1842",
        title: "ABC-2324: Paid call payment",
        isNew: true,
        avatarName: "sam",
        stateTag: nil,
        signals: [.icon("exclamationmark.triangle.fill", tint: .red, hint: "GitLab cannot merge it: rebase on dev and solve the conflicts")],
        author: "sam",
        authorTint: nil,
        status: .preview,
        pipelineURL: nil,
        webURL: URL(string: "https://gitlab.com/example/app/-/merge_requests/1842"),
        linkText: "!1842 ABC-2324: Paid call payment"
    )
}
