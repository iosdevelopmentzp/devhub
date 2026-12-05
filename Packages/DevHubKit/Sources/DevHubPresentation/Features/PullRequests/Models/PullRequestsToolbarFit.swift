import Foundation

struct PullRequestsToolbarFit: Equatable {
    var showsMenuLabels: Bool
    var hasActionRow: Bool

    static let labelsMinWidth: CGFloat = 860
    static let oneRowMinWidth: CGFloat = 700

    static func fit(forWidth width: CGFloat) -> PullRequestsToolbarFit {
        PullRequestsToolbarFit(showsMenuLabels: width >= labelsMinWidth, hasActionRow: width < oneRowMinWidth)
    }
}
