import Foundation

struct PullRequestDetailsAnchorChip: Identifiable, Equatable {
    let id: PullRequestDetailsAnchor
    var title: String
    var count: String?
    var hint: String

    static let preview = PullRequestDetailsAnchorChip(id: .conversation, title: "Conversation", count: "2", hint: "Scroll to the conversation")
}
