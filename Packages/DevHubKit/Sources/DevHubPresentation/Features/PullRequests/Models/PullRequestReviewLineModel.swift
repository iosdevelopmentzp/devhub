import Foundation
import DevHubUI

struct PullRequestReviewLineModel: Identifiable, Equatable {
    struct Person: Identifiable, Equatable {
        let id: String
        var name: String
        var avatarName: String
        var systemImage: String
        var tint: Tint
        var hint: String
        var isTeam = false
    }

    let id: String
    var title: String
    var people: [Person]
    var emptyText: String? = nil

    static let preview = PullRequestReviewLineModel(
        id: "approved",
        title: "Approved by",
        people: [Person(id: "robin", name: "robin", avatarName: "robin", systemImage: "checkmark.seal.fill", tint: .green, hint: "robin approved this merge request")]
    )
}
