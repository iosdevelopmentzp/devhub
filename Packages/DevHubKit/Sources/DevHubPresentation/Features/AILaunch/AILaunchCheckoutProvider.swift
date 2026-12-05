import Foundation
import DevHubDomain

@MainActor
protocol AILaunchCheckoutProvider: AnyObject {
    var mainCheckoutPath: String { get }
    var gitSettings: GitSettings { get }
    func worktree(atPath path: String) -> Worktree?
    func checkoutPath(forBranch name: String) -> String?
    func createAndBootstrap(branch: String) async -> Bool
}
