import Foundation

enum BranchPathDestination: Equatable {
    case gitChanges
    case git
    case pullRequest(Int)
    case pullRequests
}
