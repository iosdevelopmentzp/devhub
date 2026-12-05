import Foundation

enum PullRequestLocalState: Equatable {
    case active(path: String, isMain: Bool)
    case mainCheckout(path: String)
    case worktree(path: String)
    case local
    case none
}
