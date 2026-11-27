import Foundation

package enum CIFailurePolicy {

    package static func kind(of workflow: CIWorkflow, failedTests: [String: [CITestResult]], flaky: [CIFlakyTest]) -> CIFailureKind {
        let failedJobs = workflow.jobs.filter { $0.status == .failed }
        guard failedJobs.isEmpty == false else { return .noTests(job: workflow.name.isEmpty ? "The workflow" : workflow.name) }
        var total = 0
        var unconfirmed: CIFailureKind?
        for job in failedJobs {
            let tests = (failedTests[job.id] ?? []).filter(\.isFailure)
            guard tests.isEmpty == false else { return .noTests(job: job.name) }
            let scopedFlaky = FlakyTestPolicy.scoped(flaky, job: job.name, workflow: workflow.name)
            let unknown = tests.filter { FlakyTestPolicy.isFlaky($0, in: scopedFlaky) == false }
            if unknown.isEmpty == false, unconfirmed == nil {
                unconfirmed = .unconfirmedTests(job: job.name, count: unknown.count)
            }
            total += tests.count
        }
        return unconfirmed ?? .allFlaky(testCount: total)
    }
}
