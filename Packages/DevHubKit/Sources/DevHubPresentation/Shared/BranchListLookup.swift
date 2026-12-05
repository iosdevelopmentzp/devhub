import Foundation
import DevHubDomain
import DevHubUI

@MainActor
protocol BranchListLookup: AnyObject {
    var localBranchNames: Set<String> { get }
    func localBranch(named name: String) -> GitBranch?
    func pullRequestTargets(for branch: String) -> [String]
}
