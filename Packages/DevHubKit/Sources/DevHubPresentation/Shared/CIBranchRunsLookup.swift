import Foundation
import DevHubDomain

@MainActor
protocol CIBranchRunsLookup: AnyObject {
    var isAvailable: Bool { get }
    var loadedBranch: String? { get }
    var run: CIRun? { get }
    var workflows: [CIWorkflow] { get }
}
