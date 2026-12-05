import Foundation

struct NewPullRequestFormModel: Equatable {
    var heading: String
    var cardTitle: String
    var createTitle: String
    var createHint: String
    var canCreate: Bool
    var isBusy: Bool
    var busyText: String?
    var showsMergeOptions: Bool

    static let preview = NewPullRequestFormModel(
        heading: "New merge request from feature/ABC-2324-paid-call",
        cardTitle: "New merge request",
        createTitle: "Push & Create",
        createHint: "Push the branch with git push -u <remote> feature/ABC-2324-paid-call, then create the merge request",
        canCreate: true,
        isBusy: false,
        busyText: nil,
        showsMergeOptions: true
    )
}
