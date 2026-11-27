import Foundation
import Testing
@testable import DevHubDomain

@Suite struct FlakyTrackingPolicyTests {
    private let test = CITestResult(className: "LoginTests", name: "testRetry", result: "failure", runTime: 1, message: "boom")
    private let other = CITestResult(className: "FeedTests", name: "testScroll", result: "failure", runTime: 1, message: nil)
    private let date = Date(timeIntervalSince1970: 1_000)

    private var pass: CITestResult {
        CITestResult(className: test.className, name: test.name, result: "success", runTime: 1, message: nil)
    }

    private func record(_ id: String, run: String?, status: CheckStatus, jobs: [(String, CheckStatus)], failed: [String: [CITestResult]] = [:]) -> CIWorkflowRecord {
        let workflow = CIWorkflow(id: id, name: "build", status: status, runID: run, jobs: jobs.map { CIJob(id: "\(id)-\($0.0)", name: $0.0, status: $0.1, isApproval: false) })
        return CIWorkflowRecord(workflow: workflow, failedTests: failed, recordedAt: date)
    }

    @Test func aTestFlakesWhenItExplicitlyPassesInTheSameRun() {
        let failed = record("w1", run: "p1", status: .failed, jobs: [("unit", .failed)], failed: ["w1-unit": [test]])
        let passed = record("w2", run: "p1", status: .success, jobs: [("unit", .success)])

        let candidates = FlakyTrackingPolicy.candidates(in: passed.workflow, earlier: [failed])
        #expect(candidates == ["w2-unit": [test]])
        #expect(FlakyTrackingPolicy.flakes(in: passed.workflow, candidates: candidates, results: ["w2-unit": [pass]]) == [
            CIFlakyTest(className: "LoginTests", name: "testRetry", jobName: "unit", workflowName: "build", timesFlaked: 1, source: .devhub),
        ])
    }

    @Test func aPassedJobInAFailedWorkflowCountsToo() {
        let failed = record("w1", run: "p1", status: .failed, jobs: [("unit", .failed), ("ui", .failed)], failed: ["w1-unit": [test], "w1-ui": [other]])
        let rerun = record("w2", run: "p1", status: .failed, jobs: [("unit", .success), ("ui", .failed)], failed: ["w2-ui": [other]])

        let candidates = FlakyTrackingPolicy.candidates(in: rerun.workflow, earlier: [failed])
        #expect(FlakyTrackingPolicy.flakes(in: rerun.workflow, candidates: candidates, results: ["w2-unit": [pass]]).map(\.name) == ["testRetry"])
    }

    @Test func anotherRunOrAStillFailingTestIsNoFlake() {
        let failed = record("w1", run: "p1", status: .failed, jobs: [("unit", .failed)], failed: ["w1-unit": [test]])
        let otherRun = record("w2", run: "p2", status: .success, jobs: [("unit", .success)])
        let noRun = record("w3", run: nil, status: .success, jobs: [("unit", .success)])
        let stillFailing = record("w4", run: "p1", status: .failed, jobs: [("unit", .failed)], failed: ["w4-unit": [test]])

        #expect(FlakyTrackingPolicy.candidates(in: otherRun.workflow, earlier: [failed]).isEmpty)
        #expect(FlakyTrackingPolicy.candidates(in: noRun.workflow, earlier: [failed]).isEmpty)
        let candidates = FlakyTrackingPolicy.candidates(in: stillFailing.workflow, earlier: [failed])
        #expect(FlakyTrackingPolicy.flakes(in: stillFailing.workflow, candidates: candidates, results: ["w4-unit": [test]]).isEmpty)
    }

    @Test func aPassingJobDoesNotConfirmAnOmittedSkippedOrStillFailingTest() {
        let workflow = record("w2", run: "p1", status: .success, jobs: [("unit", .success)]).workflow
        let candidates = ["w2-unit": [test]]
        let skipped = CITestResult(className: test.className, name: test.name, result: "skipped", runTime: nil, message: nil)

        #expect(FlakyTrackingPolicy.flakes(in: workflow, candidates: candidates, results: [:]).isEmpty)
        #expect(FlakyTrackingPolicy.flakes(in: workflow, candidates: candidates, results: ["w2-unit": [skipped]]).isEmpty)
        #expect(FlakyTrackingPolicy.flakes(in: workflow, candidates: candidates, results: ["w2-unit": [pass, test]]).isEmpty)
    }

    @Test func addCountsAgainAndKeepsTheNewestFirst() {
        let flake = CIFlakyTest(className: "LoginTests", name: "testRetry", jobName: "unit", workflowName: "build", timesFlaked: 1, source: .devhub)
        let second = CIFlakyTest(className: "FeedTests", name: "testScroll", jobName: nil, workflowName: nil, timesFlaked: 1, source: .devhub)

        let once = FlakyTrackingPolicy.add([flake], to: [], at: date)
        let twice = FlakyTrackingPolicy.add([flake, second], to: once, at: date.addingTimeInterval(60))

        #expect(twice.map(\.name) == ["testRetry", "testScroll"])
        #expect(twice.map(\.timesFlaked) == [2, 1])
        #expect(twice.first?.lastFlakedAt == date.addingTimeInterval(60))
        #expect(FlakyTrackingPolicy.tests(twice).allSatisfy { $0.source == .devhub })
    }

    @Test func theHigherCountWinsTheMerge() {
        let insights = [CIFlakyTest(className: "LoginTests", name: "testRetry", jobName: "unit", workflowName: "build", timesFlaked: 5)]
        let ledger = [
            CIFlakyTest(className: "LoginTests", name: "testRetry", jobName: "unit", workflowName: "build", timesFlaked: 2, source: .devhub),
            CIFlakyTest(className: "FeedTests", name: "testScroll", jobName: nil, workflowName: nil, timesFlaked: 3, source: .devhub),
        ]

        let merged = FlakyTrackingPolicy.merged(insights: insights, ledger: ledger)

        #expect(merged.map(\.name) == ["testScroll", "testRetry"])
        #expect(merged.map(\.source) == [.devhub, .insights])
    }
}
