import Foundation
import DevHubDomain
import DevHubUI

struct RemoteBranchRowModel: Identifiable, Equatable {
    let id: RemoteBranch.ID
    var remoteName: String
    var localName: String
    var facts: [TagModel]
    var pullRequest: BranchPullRequestModel?
    var ticket: TicketModel?
    var dateText: String?
    var author: String
    var subject: String
    var checkOutHint: String
    var canBuild: Bool
    var canCreateWorktree: Bool
    var areActionsEnabled: Bool
    var isCheckingOwner = false

    var hasFacts: Bool {
        facts.isEmpty == false || pullRequest != nil || ticket != nil
    }

    static let preview = RemoteBranchRowModel(
        id: "origin/feature/ABC-2401-gifts",
        remoteName: "origin/feature/ABC-2401-gifts",
        localName: "feature/ABC-2401-gifts",
        facts: [TagModel("local", tint: .blue, systemImage: "laptopcomputer", hint: "A local branch with this name exists")],
        pullRequest: .preview,
        ticket: .preview,
        dateText: "3 days ago",
        author: "sam",
        subject: "ABC-2401: Gift animation",
        checkOutHint: "Switch to the local branch",
        canBuild: true,
        canCreateWorktree: true,
        areActionsEnabled: true
    )
}
