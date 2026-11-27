import Foundation
import Observation
import DevHubDomain

@MainActor
@Observable
final class CIWorkflowHistory {
    private(set) var records: [Int: [CIWorkflowRecord]] = [:]

    @ObservationIgnored private let session: ProjectSession
    @ObservationIgnored private let store: any KeyValueStore
    @ObservationIgnored private let ledger: FlakyTestLedger
    @ObservationIgnored private var subscription: SubscriptionToken?

    init(session: ProjectSession, ledger: FlakyTestLedger, events: AppEvents, store: any KeyValueStore) {
        self.session = session
        self.ledger = ledger
        self.store = store
        subscription = events.subscribe { [weak self] event in
            guard let self else { return }
            guard case .projectChanged = event else { return }
            records = [:]
        }
    }

    var flakyTests: [CIFlakyTest] {
        ledger.tests
    }

    func records(for iid: Int) -> [CIWorkflowRecord] {
        records[iid] ?? []
    }

    func load(_ iid: Int) {
        guard records[iid] == nil else { return }
        records[iid] = store.decode([CIWorkflowRecord].self, forKey: key(iid)) ?? []
    }

    func remember(_ workflow: CIWorkflow, failedTests: [String: [CITestResult]], for iid: Int, flakes: [CIFlakyTest] = []) {
        guard CIHistoryPolicy.isRecordable(workflow.status) else { return }
        load(iid)
        let record = CIHistoryPolicy.record(workflow, failedTests: failedTests, at: .now)
        let current = records(for: iid)
        let kept = CIHistoryPolicy.remember(record, in: current)
        guard kept != current else { return }
        if current.contains(where: { $0.id == record.id }) == false {
            ledger.record(flakes, at: record.recordedAt)
        }
        records[iid] = kept
        store.encode(kept, forKey: key(iid))
    }

    func observe(
        _ workflow: CIWorkflow,
        failedTests: [String: [CITestResult]],
        for iid: Int,
        project: CIProject,
        ci: any CIRepository,
        activity: ActivityLog
    ) async {
        guard CIHistoryPolicy.isRecordable(workflow.status) else { return }
        load(iid)
        let projectID = session.selectedProjectID
        let earlier = records(for: iid)
        let candidates = earlier.contains(where: { $0.id == workflow.id })
            ? [:] : FlakyTrackingPolicy.candidates(in: workflow, earlier: earlier)
        var results: [String: [CITestResult]] = [:]
        for job in workflow.jobs {
            guard let candidates = candidates[job.id], candidates.isEmpty == false else { continue }
            do {
                let names = Set(candidates.map(\.name)).sorted()
                results[job.id] = try await ci.testResults(jobID: job.id, named: names, project: project)
            } catch is CancellationError {
                return
            } catch {
                activity.log("Cannot verify flaky tests in \(job.name)", detail: error.localizedDescription, outcome: .failure)
            }
        }
        guard Task.isCancelled == false, session.selectedProjectID == projectID else { return }
        remember(workflow, failedTests: failedTests, for: iid, flakes: FlakyTrackingPolicy.flakes(in: workflow, candidates: candidates, results: results))
    }

    func clear(_ iid: Int) {
        records[iid] = []
        store.remove(forKey: key(iid))
    }

    private func key(_ iid: Int) -> String {
        PullRequestsPreferenceKeys.ciHistory(projectID: session.selectedProjectID, iid: iid)
    }
}
