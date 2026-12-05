import Foundation

package struct AILaunchTestFacts: Hashable, Sendable {
    package var scheme: String
    package var checkoutName: String
    package var passed: Int
    package var failed: Int
    package var skipped: Int
    package var failures: [TestFailure]
    package var issues: [BuildIssue]

    package init(scheme: String, checkoutName: String, passed: Int, failed: Int, skipped: Int, failures: [TestFailure], issues: [BuildIssue]) {
        self.scheme = scheme
        self.checkoutName = checkoutName
        self.passed = passed
        self.failed = failed
        self.skipped = skipped
        self.failures = failures
        self.issues = issues
    }
}
