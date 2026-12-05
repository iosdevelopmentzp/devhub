import Foundation

enum PullRequestsPageMode: Equatable {
    case list
    case page(Int)
    case split(listWidth: CGFloat)

    var pageID: Int? {
        guard case .page(let id) = self else { return nil }
        return id
    }
}
