import Foundation

enum PullRequestDetailsAnchor: String, CaseIterable, Hashable {
    case overview
    case conversation
    case checks
    case files

    var scrollID: String {
        "pull-request-details:\(rawValue)"
    }
}
