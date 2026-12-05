import Foundation
import DevHubUI

struct PullRequestDetailsHeaderModel: Equatable {
    var title: String
    var reference: String
    var author: String
    var authorHint: String
    var sourceBranch: String
    var targetBranch: String
    var status: TagModel
    var ticket: TicketModel?
    var factsText: String?
    var labels: [String]

    static let preview = PullRequestDetailsHeaderMapper.model(for: .preview)
}
