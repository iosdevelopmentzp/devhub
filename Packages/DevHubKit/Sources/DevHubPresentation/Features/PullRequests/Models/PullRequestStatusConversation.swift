import Foundation

struct PullRequestStatusConversation: Equatable {
    var commentCount: Int
    var openThreadCount: Int
    var openText: String?
    var hint: String
}
