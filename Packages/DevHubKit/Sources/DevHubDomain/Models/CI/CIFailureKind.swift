import Foundation

package enum CIFailureKind: Hashable, Sendable {
    case allFlaky(testCount: Int)
    case unconfirmedTests(job: String, count: Int)
    case noTests(job: String)

    package var isFlakyOnly: Bool {
        guard case .allFlaky = self else { return false }
        return true
    }

    package var reason: String {
        switch self {
        case .allFlaky(let count):
            count == 1 ? "the failed test is flaky" : "all \(count) failed tests are flaky"
        case .unconfirmedTests(let job, let count):
            count == 1 ? "\(job) failed on a test not confirmed as flaky" : "\(job) failed on \(count) tests not confirmed as flaky"
        case .noTests(let job):
            "\(job) failed without test results"
        }
    }
}
