import Foundation
import DevHubDomain
import DevHubUI

struct PullRequestDetailsAttention: Equatable {
    struct Item: Identifiable, Equatable {
        let id: String
        var text: String
        var systemImage: String
        var tint: Tint
        var hint: String
        var anchor: PullRequestDetailsAnchor
    }

    var items: [Item]
    var launch: AILaunchRequest?

    static let preview = PullRequestDetailsAttention(
        items: [
            Item(id: "checks", text: "2 failed jobs", systemImage: "xmark.circle.fill", tint: .red, hint: "2 jobs of the pipeline failed. Click to show the checks.", anchor: .checks),
            Item(id: "threads", text: "2 open threads", systemImage: "bubble.left.and.bubble.right", tint: .orange, hint: "2 review threads wait for an answer. Click to show the conversation.", anchor: .conversation),
        ],
        launch: nil
    )
}
