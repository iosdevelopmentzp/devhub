import Foundation

package enum FlakyTrackingPolicy {
    package static let limit = 500

    private struct TestIdentity: Hashable {
        let className: String
        let name: String
    }

    private struct ScopedTestIdentity: Hashable {
        let test: TestIdentity
        let job: String?
        let workflow: String?
    }

    package static func candidates(in workflow: CIWorkflow, earlier: [CIWorkflowRecord]) -> [String: [CITestResult]] {
        guard let run = workflow.runID,
              let previous = earlier.first(where: { record in
                  record.id != workflow.id && record.workflow.runID == run && record.workflow.name == workflow.name
                      && (workflow.createdAt.flatMap { date in record.workflow.createdAt.map { $0 < date } } ?? true)
              })
        else { return [:] }

        var candidates: [String: [CITestResult]] = [:]
        for job in workflow.jobs where job.status == .success || job.status == .failed {
            guard let oldJob = previous.failedJobs.first(where: { $0.name == job.name && $0.id != job.id }),
                  let failures = previous.failedTests[oldJob.id]
            else { continue }
            candidates[job.id] = failures.filter(\.isFailure)
        }
        return candidates
    }

    package static func flakes(in workflow: CIWorkflow, candidates: [String: [CITestResult]], results: [String: [CITestResult]]) -> [CIFlakyTest] {
        var found: [ScopedTestIdentity: CIFlakyTest] = [:]
        for job in workflow.jobs {
            let outcomes = results[job.id] ?? []
            let passed = Set(outcomes.filter { $0.result == "success" }.map(key))
            let failed = Set(outcomes.filter(\.isFailure).map(key))
            for test in candidates[job.id] ?? [] where passed.contains(key(test)) && failed.contains(key(test)) == false {
                let flake = CIFlakyTest(className: test.className, name: test.name, jobName: job.name, workflowName: workflow.name, timesFlaked: 1, source: .devhub)
                found[key(flake)] = flake
            }
        }
        return sorted(Array(found.values))
    }

    package static func add(_ flakes: [CIFlakyTest], to records: [FlakyTestRecord], at date: Date) -> [FlakyTestRecord] {
        var kept = records
        for flake in flakes {
            if let index = kept.firstIndex(where: {
                $0.className == flake.className && $0.name == flake.name && $0.jobName == flake.jobName && $0.workflowName == flake.workflowName
            }) {
                let old = kept[index]
                kept[index] = FlakyTestRecord(className: old.className, name: old.name, jobName: flake.jobName ?? old.jobName, workflowName: flake.workflowName ?? old.workflowName, timesFlaked: old.timesFlaked + flake.timesFlaked, lastFlakedAt: date)
            } else {
                kept.append(FlakyTestRecord(className: flake.className, name: flake.name, jobName: flake.jobName, workflowName: flake.workflowName, timesFlaked: flake.timesFlaked, lastFlakedAt: date))
            }
        }
        return Array(kept.sorted { $0.lastFlakedAt > $1.lastFlakedAt }.prefix(limit))
    }

    package static func tests(_ records: [FlakyTestRecord]) -> [CIFlakyTest] {
        records.map { CIFlakyTest(className: $0.className, name: $0.name, jobName: $0.jobName, workflowName: $0.workflowName, timesFlaked: $0.timesFlaked, source: .devhub) }
    }

    package static func merged(insights: [CIFlakyTest], ledger: [CIFlakyTest]) -> [CIFlakyTest] {
        var best: [ScopedTestIdentity: CIFlakyTest] = [:]
        for test in insights + ledger {
            let id = key(test)
            if let current = best[id], current.timesFlaked >= test.timesFlaked { continue }
            best[id] = test
        }
        return sorted(Array(best.values))
    }

    private static func key(_ test: CITestResult) -> TestIdentity {
        TestIdentity(className: test.className, name: test.name)
    }

    private static func key(_ test: CIFlakyTest) -> ScopedTestIdentity {
        ScopedTestIdentity(test: TestIdentity(className: test.className, name: test.name), job: test.jobName, workflow: test.workflowName)
    }

    private static func sorted(_ flakes: [CIFlakyTest]) -> [CIFlakyTest] {
        flakes.sorted {
            ($0.className, $0.name, $0.jobName ?? "", $0.workflowName ?? "")
                < ($1.className, $1.name, $1.jobName ?? "", $1.workflowName ?? "")
        }
    }
}
