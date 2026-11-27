import Foundation
import Observation
import DevHubDomain
import DevHubUI

@MainActor
@Observable
final class CIAutoRerunStore: CIAutoRerunLookup {
    private(set) var plans: [Int: CIAutoRerunPlan] = [:]
    private(set) var onlyFlaky = true
    private(set) var notices: [Int: CIAutoRerunNotice] = [:]

    @ObservationIgnored private let repository: CodeHostRepository
    @ObservationIgnored private let ci: any CIRepository
    @ObservationIgnored private let projects: CIProjectResolver
    @ObservationIgnored private let history: CIWorkflowHistory
    @ObservationIgnored private let remote: any CodeHostLookup
    @ObservationIgnored private let session: ProjectSession
    @ObservationIgnored private let activity: ActivityLog
    @ObservationIgnored private let notifier: Notifier
    @ObservationIgnored private let events: AppEvents
    @ObservationIgnored private let store: any KeyValueStore
    @ObservationIgnored private var isPolling = false
    @ObservationIgnored private var pollingTask: Task<Void, Never>?
    @ObservationIgnored private var checking: Set<Int> = []
    @ObservationIgnored private var loggedErrors: [Int: String] = [:]
    @ObservationIgnored private var loggedFlakyError: String?
    @ObservationIgnored private var flakyCache: FlakyCache?
    @ObservationIgnored private var subscription: SubscriptionToken?

    static let pollInterval: Duration = .seconds(60)
    static let flakyListAge: TimeInterval = 600
    private static let failedTestJobLimit = 5

    init(
        repository: CodeHostRepository,
        ci: any CIRepository,
        projects: CIProjectResolver,
        history: CIWorkflowHistory,
        remote: any CodeHostLookup,
        session: ProjectSession,
        activity: ActivityLog,
        notifier: Notifier,
        events: AppEvents,
        store: any KeyValueStore
    ) {
        self.repository = repository
        self.ci = ci
        self.projects = projects
        self.history = history
        self.remote = remote
        self.session = session
        self.activity = activity
        self.notifier = notifier
        self.events = events
        self.store = store
        plans = Self.loadPlans(from: store, projectID: session.selectedProjectID)
        onlyFlaky = Self.loadOnlyFlaky(from: store, projectID: session.selectedProjectID)
        subscription = events.subscribe { [weak self] event in
            guard let self else { return }
            guard case .projectChanged = event else { return }
            pollingTask?.cancel()
            pollingTask = nil
            loggedErrors = [:]
            loggedFlakyError = nil
            flakyCache = nil
            notices = [:]
            plans = Self.loadPlans(from: store, projectID: session.selectedProjectID)
            onlyFlaky = Self.loadOnlyFlaky(from: store, projectID: session.selectedProjectID)
            resumePolling()
        }
    }

    var words: CodeHostWords {
        remote.words
    }

    func plan(for iid: Int) -> CIAutoRerunPlan? {
        plans[iid]
    }

    func notice(for iid: Int) -> CIAutoRerunNotice? {
        notices[iid]
    }

    func startPolling() {
        isPolling = true
        resumePolling()
    }

    func setOnlyFlaky(_ enabled: Bool) {
        guard enabled != onlyFlaky else { return }
        onlyFlaky = enabled
        store.set(enabled ? nil : "any", forKey: PullRequestsPreferenceKeys.autoRerunOnlyFlaky(projectID: session.selectedProjectID))
        activity.log(enabled ? "Auto re-run: only flaky failures" : "Auto re-run: every failure", detail: Self.modeText(onlyFlaky: enabled), outcome: .info)
    }

    func start(_ iid: Int, maxAttempts: Int) {
        guard plans[iid] == nil, maxAttempts > 0 else { return }
        notices[iid] = nil
        plans[iid] = CIAutoRerunPlan(iid: iid, maxAttempts: maxAttempts, attempts: 0, handledWorkflowIDs: [], lastRerunAt: nil, onlyFlaky: onlyFlaky)
        save()
        activity.log(
            "Auto re-run on for \(words.reference(iid))",
            detail: "DevHub runs the failed CircleCI jobs again each time a workflow fails, up to \(CountText.count(maxAttempts, "time", "times")). \(Self.modeText(onlyFlaky: onlyFlaky))",
            outcome: .info
        )
        resumePolling()
        Task { await self.check(iid) }
    }

    func stop(_ iid: Int) {
        guard plans[iid] != nil else { return }
        plans[iid] = nil
        loggedErrors[iid] = nil
        notices[iid] = nil
        save()
        activity.log("Auto re-run off for \(words.reference(iid))", detail: "", outcome: .info)
    }

    func check(_ iid: Int) async {
        guard plans[iid] != nil, checking.contains(iid) == false else { return }
        let projectID = session.selectedProjectID
        checking.insert(iid)
        defer { checking.remove(iid) }
        do {
            let url = try await remote.codeHost()
            let details = try await repository.details(iid: iid, repository: url)
            guard session.selectedProjectID == projectID, projects.hasProvider(for: details.jobs) else { return }
            let project = projects.project(for: details.jobs)
            var workflows: [CIWorkflow] = []
            for workflowID in CIPolicy.workflowIDs(of: details.jobs) {
                workflows.append(try await ci.workflow(id: workflowID, project: project))
            }
            guard session.selectedProjectID == projectID, Task.isCancelled == false else { return }
            loggedErrors[iid] = nil
            if notices[iid]?.isProblem == true, plans[iid] != nil {
                notices[iid] = nil
            }
            await act(on: CIAutoRerunPolicy.current(workflows), of: iid, project: project, jobs: details.jobs)
        } catch is CancellationError {
        } catch {
            guard session.selectedProjectID == projectID else { return }
            report(error, of: iid)
        }
    }

    private func act(on workflows: [CIWorkflow], of iid: Int, project: CIProject, jobs: [PipelineJob]) async {
        guard let plan = plans[iid] else { return }
        let projectID = session.selectedProjectID
        let reference = words.reference(iid)
        var testsByWorkflow: [String: [String: [CITestResult]]] = [:]
        var decisions: [CIAutoRerunPolicy.Decision] = []
        for workflow in workflows {
            var failure: CIFailureKind?
            if plan.onlyFlaky, workflow.status == .failed, plan.handledWorkflowIDs.contains(workflow.id) == false {
                let tests = await failedTests(of: workflow, project: project)
                testsByWorkflow[workflow.id] = tests
                guard plans[iid] == plan, session.selectedProjectID == projectID, Task.isCancelled == false else { return }
                await history.observe(workflow, failedTests: tests, for: iid, project: project, ci: ci, activity: activity)
                var insights: [CIFlakyTest] = []
                if tests.values.contains(where: { $0.isEmpty == false }),
                   let source = await insightsProject(for: workflow, jobs: jobs, fallback: project) {
                    insights = await flakyTests(project: source)
                }
                failure = CIFailurePolicy.kind(of: workflow, failedTests: tests, flaky: FlakyTrackingPolicy.merged(insights: insights, ledger: history.flakyTests))
            } else if workflow.status == .success {
                await history.observe(workflow, failedTests: [:], for: iid, project: project, ci: ci, activity: activity)
            }
            guard plans[iid] == plan, session.selectedProjectID == projectID, Task.isCancelled == false else { return }
            decisions.append(CIAutoRerunPolicy.decision(for: workflow, plan: plan, failure: failure, now: .now, allowsDiagnosticRetry: projects.allowsDiagnosticRetry))
        }
        switch CIAutoRerunPolicy.outcome(of: decisions) {
        case .wait:
            break
        case .rerun:
            let failed = zip(workflows, decisions).filter { $0.1 == .rerun || $0.1 == .diagnosticRetry }
            await rerun(failed, of: iid, project: project, failedTests: testsByWorkflow)
        case .succeeded:
            finish(iid, title: "\(words.checksTitle) of \(reference) passed", body: afterText(plan.attempts), outcome: .success, symbol: .rerun, notice: "\(words.checksTitle) passed")
        case .cancelled:
            finish(iid, title: "Auto re-run of \(reference) stopped", body: "A CircleCI workflow was cancelled", outcome: .info, symbol: .stopped, notice: "Stopped: a CircleCI workflow was cancelled")
        case .exhausted:
            finish(iid, title: "Auto re-run of \(reference) gave up", body: "The \(words.checks) failed again after \(CountText.count(plan.maxAttempts, "re-run", "re-runs"))", outcome: .failure, symbol: .stopped, notice: "Gave up after \(CountText.count(plan.maxAttempts, "re-run", "re-runs"))")
        case .stopped(let reason):
            finish(iid, title: "Auto re-run of \(reference) stopped", body: "No re-run: \(reason). \(Self.onlyFlakyAdvice)", outcome: .failure, symbol: .stopped, notice: "Stopped: \(reason)")
        }
    }

    private func rerun(_ workflows: [(CIWorkflow, CIAutoRerunPolicy.Decision)], of iid: Int, project: CIProject, failedTests: [String: [String: [CITestResult]]]) async {
        let reference = words.reference(iid)
        let projectID = session.selectedProjectID
        var didRerun = false
        for (workflow, decision) in workflows {
            guard let plan = plans[iid], plan.attempts < plan.maxAttempts else { break }
            let diagnostic = decision == .diagnosticRetry
            if diagnostic, plan.usedDiagnosticRetry { continue }
            let tests: [String: [CITestResult]]
            if let known = failedTests[workflow.id] {
                tests = known
            } else {
                tests = await self.failedTests(of: workflow, project: project)
            }
            guard plans[iid] == plan, session.selectedProjectID == projectID, Task.isCancelled == false else { break }
            await history.observe(workflow, failedTests: tests, for: iid, project: project, ci: ci, activity: activity)
            guard plans[iid] == plan, session.selectedProjectID == projectID, Task.isCancelled == false else { break }
            if diagnostic {
                plans[iid]?.usedDiagnosticRetry = true
                save()
            }
            do {
                try await ci.rerun(workflowID: workflow.id, fromFailed: true, project: project)
            } catch {
                guard session.selectedProjectID == projectID else { break }
                report(error, of: iid)
                continue
            }
            guard var updated = plans[iid], session.selectedProjectID == projectID else { break }
            updated.attempts += 1
            updated.handledWorkflowIDs.insert(workflow.id)
            updated.lastRerunAt = .now
            plans[iid] = updated
            save()
            didRerun = true
            let title = "Re-run \(updated.attempts) of \(updated.maxAttempts): \(workflow.name) of \(reference)"
            let detail = diagnostic ? "One diagnostic re-run to check unconfirmed tests" : "The failed jobs run again (circleci workflow rerun --from-failed)"
            activity.log(title, detail: detail, outcome: .info, kind: .requestChecks, target: .pullRequest(iid: iid))
            notifier.notify(.requestChecks, symbol: .rerun, title: title, body: nil, target: .pullRequest(iid: iid))
        }
        if didRerun {
            events.post(.pullRequestChecksChanged(iid: iid))
        }
    }

    private func insightsProject(for workflow: CIWorkflow, jobs: [PipelineJob], fallback: CIProject) async -> CIProject? {
        guard projects.configuredSlug == nil else { return fallback }
        do {
            let details = try await ci.workflowDetails(id: workflow.id, project: fallback)
            return projects.project(for: jobs, workflowSlug: details.projectSlug)
        } catch is CancellationError {
            return nil
        } catch {
            activity.log("Cannot identify the CircleCI project", detail: error.localizedDescription, outcome: .failure)
            return nil
        }
    }

    private func failedTests(of workflow: CIWorkflow, project: CIProject) async -> [String: [CITestResult]] {
        var failedTests: [String: [CITestResult]] = [:]
        for job in workflow.jobs.filter({ $0.status == .failed }).prefix(Self.failedTestJobLimit) {
            do {
                failedTests[job.id] = try await ci.failedTests(jobID: job.id, project: project)
            } catch {
                activity.log("Cannot read the failed tests of \(job.name)", detail: error.localizedDescription, outcome: .failure)
            }
        }
        return failedTests
    }

    private func flakyTests(project: CIProject) async -> [CIFlakyTest] {
        if let flakyCache, flakyCache.project == project, Date.now.timeIntervalSince(flakyCache.readAt) < Self.flakyListAge {
            return flakyCache.tests
        }
        var tests: [CIFlakyTest] = []
        do {
            tests = try await ci.flakyTests(project: project)
            loggedFlakyError = nil
        } catch {
            let message = error.localizedDescription
            if message != loggedFlakyError {
                loggedFlakyError = message
                activity.log("Cannot read the flaky tests of CircleCI", detail: message, outcome: .failure)
            }
        }
        flakyCache = FlakyCache(project: project, tests: tests, readAt: .now)
        return tests
    }

    static func modeText(onlyFlaky: Bool) -> String {
        onlyFlaky
            ? "A re-run requires confirmed flaky tests unless the project allows one diagnostic re-run. A failure without test results stops the plan"
            : "A re-run happens after every failure"
    }

    private func finish(_ iid: Int, title: String, body: String, outcome: ActivityEvent.Outcome, symbol: NotificationSymbol, notice: String) {
        plans[iid] = nil
        loggedErrors[iid] = nil
        notices[iid] = CIAutoRerunNotice(text: notice, detail: "\(title). \(body)", isProblem: outcome != .success)
        save()
        activity.log(title, detail: body, outcome: outcome, kind: .requestChecks, target: .pullRequest(iid: iid))
        notifier.notify(.requestChecks, symbol: symbol, title: title, body: body, target: .pullRequest(iid: iid))
    }

    private func report(_ error: Error, of iid: Int) {
        let message = error.localizedDescription
        guard loggedErrors[iid] != message else { return }
        loggedErrors[iid] = message
        let title = "Auto re-run of \(words.reference(iid)) cannot read the \(words.checks)"
        notices[iid] = CIAutoRerunNotice(text: "Cannot read the \(words.checks), DevHub tries again every minute", detail: "\(title): \(message)", isProblem: true)
        activity.log(title, detail: message, outcome: .failure)
    }

    static let onlyFlakyAdvice = "Turn off \"Only flaky failures\" in the Auto re-run menu to re-run after every failure."

    private func afterText(_ attempts: Int) -> String {
        attempts == 0 ? "No re-run was needed" : "After \(CountText.count(attempts, "re-run", "re-runs")) of the failed jobs"
    }

    private func resumePolling() {
        guard isPolling, pollingTask == nil, plans.isEmpty == false else { return }
        pollingTask = Task { [weak self] in
            while Task.isCancelled == false {
                guard let self else { return }
                guard plans.isEmpty == false else {
                    pollingTask = nil
                    return
                }
                for iid in plans.keys.sorted() {
                    await check(iid)
                }
                try? await Task.sleep(for: Self.pollInterval)
            }
        }
    }

    private func save() {
        let kept = plans.values.sorted { $0.iid < $1.iid }
        store.encode(kept.isEmpty ? nil : kept, forKey: PullRequestsPreferenceKeys.autoRerun(projectID: session.selectedProjectID))
    }

    private static func loadOnlyFlaky(from store: any KeyValueStore, projectID: String) -> Bool {
        store.string(forKey: PullRequestsPreferenceKeys.autoRerunOnlyFlaky(projectID: projectID)) != "any"
    }

    private static func loadPlans(from store: any KeyValueStore, projectID: String) -> [Int: CIAutoRerunPlan] {
        let plans = store.decode([CIAutoRerunPlan].self, forKey: PullRequestsPreferenceKeys.autoRerun(projectID: projectID)) ?? []
        return Dictionary(plans.map { ($0.iid, $0) }, uniquingKeysWith: { first, _ in first })
    }
}

private struct FlakyCache {
    let project: CIProject
    let tests: [CIFlakyTest]
    let readAt: Date
}
