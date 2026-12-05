import Foundation
import DevHubDomain
import DevHubUI

struct GitHeaderModel: Equatable {
    var branchTitle: String
    var branchCopyValue: String
    var head: String
    var ticket: TicketModel?
    var upstreamFact: TagModel?
    var baseFact: TagModel?
    var stashFact: TagModel?
    var operationText: String?
    var canContinueOperation: Bool
    var conflictsLaunch: AILaunchRequest?
    var primaryActions: [GitHeaderActionModel]
    var moreActions: [GitHeaderActionModel]
    var pills: [ConfigActionItemModel]
    var webBranch: String?
    var newPullRequestHint: String
    var branchOnWebHint: String
    var forcePushMessage: String
    var rebaseMessage: String

    var actions: [GitHeaderActionModel] {
        primaryActions + moreActions
    }

    var hasFacts: Bool {
        ticket != nil || upstreamFact != nil || baseFact != nil || stashFact != nil
    }

    static let preview = GitHeaderModel(
        branchTitle: "feature/ABC-2324-paid-call",
        branchCopyValue: "feature/ABC-2324-paid-call",
        head: "a1b2c3d",
        ticket: .preview,
        upstreamFact: TagModel("origin/feature/ABC-2324-paid-call", systemImage: "icloud", hint: "The remote branch of this branch"),
        baseFact: TagModel("12 behind · 4 ahead of origin/dev", systemImage: "arrow.triangle.branch", hint: "Compared with origin/dev"),
        stashFact: TagModel("1 stashed", systemImage: "tray.full", hint: "1 entry in git stash. Click to see it."),
        operationText: nil,
        canContinueOperation: false,
        conflictsLaunch: nil,
        primaryActions: [.preview],
        moreActions: [],
        pills: [.preview],
        webBranch: "feature/ABC-2324-paid-call",
        newPullRequestHint: "Open a new merge request for feature/ABC-2324-paid-call on GitLab",
        branchOnWebHint: "Open feature/ABC-2324-paid-call on GitLab",
        forcePushMessage: "Force push feature/ABC-2324-paid-call?",
        rebaseMessage: "Rebase feature/ABC-2324-paid-call on origin/dev?"
    )
}
