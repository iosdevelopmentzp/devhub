import Foundation

package enum AILaunchFacts: Hashable, Sendable {
    case none
    case text(String)
    case build(scheme: String, checkoutName: String, issues: [BuildIssue])
    case tests(AILaunchTestFacts)
    case crash(CrashReport, checkoutName: String)
    case reviewThreads(AILaunchReviewFacts)
}
