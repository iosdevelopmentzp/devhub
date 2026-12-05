import Foundation
import DevHubDomain
import DevHubUI

enum BranchPathDestinationMapper {
    static func destination(for step: FlowStep.ID, status: BranchStatus) -> BranchPathDestination {
        switch step {
        case "changes":
            return .gitChanges
        case "push":
            return .git
        default:
            guard case .value(let request) = status.request else { return .pullRequests }
            return .pullRequest(request.number)
        }
    }
}
