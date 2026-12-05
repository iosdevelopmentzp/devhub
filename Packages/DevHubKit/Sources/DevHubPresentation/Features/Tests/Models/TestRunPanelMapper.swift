import Foundation
import DevHubDomain
import DevHubUI

enum TestRunPanelMapper {
    static func model(for run: TestRun) -> TestRunPanelModel {
        let counts = TestRunText.counts(passed: run.passed, failed: run.failed, skipped: run.skipped)
        let failures = rows(for: run.failures, attachments: attachmentsByTest(run))
        let slowest = TestResultsPolicy.slowest(run.cases)
        let failedAgain = TestResultsPolicy.onlyTests(run.cases)
        let issues = BuildIssuesMapper.rows(for: run.issues)
        var model = TestRunPanelModel(
            title: "",
            detail: nil,
            icon: "checkmark.diamond",
            tint: .blue,
            status: TagModel("Running", tint: .blue, systemImage: "arrow.triangle.2.circlepath"),
            isRunning: run.isRunning,
            step: nil,
            failuresTitle: failures.isEmpty ? nil : CountText.count(failures.count, "failed test"),
            failures: failures,
            slowestTitle: slowest.isEmpty || run.isRunning ? nil : "Slowest tests",
            slowest: run.isRunning ? [] : slowest.map(slowRow),
            issuesTitle: issues.isEmpty ? nil : BuildIssuesMapper.title(for: run.issues),
            issues: issues,
            resultBundlePath: run.resultBundlePath,
            canRunAgain: run.isRunning == false,
            runFailedTitle: run.isRunning || failedAgain.isEmpty ? nil : "Run \(CountText.count(failedAgain.count, "Failed Test", "Failed Tests")) Again",
            canFix: run.isRunning == false && (run.failures.isEmpty == false || run.issues.isEmpty == false)
        )
        model.sections = sections(of: model)
        switch run.phase {
        case .running(let step):
            model.title = run.onlyTests.isEmpty ? "Testing \(run.scheme) on \(run.simulatorName)…" : "Running \(CountText.count(run.onlyTests.count, "failed test")) of \(run.scheme) again…"
            model.step = step
            model.detail = run.total > 0 ? counts : nil
        case .finished(let status, let date):
            model.title = "Tests · \(run.scheme)"
            model.icon = status == .passed ? "checkmark.diamond.fill" : "xmark.diamond.fill"
            model.tint = status == .passed ? .green : .red
            model.status = TagModel(status == .passed ? "Passed" : failedText(run), tint: model.tint, systemImage: model.icon)
            model.detail = [counts, DurationFormat.text(date.timeIntervalSince(run.startedAt)), run.simulatorName].joined(separator: " · ")
        case .notRun(let message, _):
            model.title = "Tests · \(run.scheme)"
            model.icon = "exclamationmark.triangle.fill"
            model.tint = .orange
            model.status = TagModel("Did not run", tint: .orange, systemImage: model.icon)
            model.detail = message
        }
        return model
    }

    static func rows(for failures: [TestFailure], attachments: [String: [TestAttachment]] = [:]) -> [TestFailureRowModel] {
        failures.enumerated().map { index, failure in
            let location = failure.file.map { file in failure.line.map { "\(file):\($0)" } ?? file }
            return TestFailureRowModel(
                id: index,
                test: failure.test,
                location: location,
                message: failure.message,
                path: failure.path,
                line: failure.line,
                hint: failure.path.map { path in "Open \(path)" + (failure.line.map { " at line \($0)" } ?? "") } ?? failure.message,
                attachments: (failure.test.flatMap { attachments[$0] } ?? []).map(attachmentRow)
            )
        }
    }

    private static func sections(of model: TestRunPanelModel) -> [TestRunPanelSection] {
        [
            model.failuresTitle == nil ? nil : TestRunPanelSection.failures,
            model.issuesTitle == nil ? nil : .issues,
            model.slowestTitle == nil ? nil : .slowest
        ].compactMap { $0 }
    }

    private static func failedText(_ run: TestRun) -> String {
        let failed = max(run.failed, run.failures.count)
        return failed > 0 ? "\(failed) failed" : "Failed"
    }

    private static func attachmentsByTest(_ run: TestRun) -> [String: [TestAttachment]] {
        var byTest: [String: [TestAttachment]] = [:]
        for item in TestResultsPolicy.failed(run.cases) {
            let attachments = TestResultsPolicy.attachments(run.attachments, of: item)
            guard attachments.isEmpty == false else { continue }
            byTest[item.title] = attachments
        }
        return byTest
    }

    private static func attachmentRow(_ attachment: TestAttachment) -> TestAttachmentRowModel {
        TestAttachmentRowModel(
            id: attachment.path,
            name: attachment.name,
            path: attachment.path,
            isImage: attachment.isImage,
            hint: attachment.isImage ? "Open \(attachment.name) in Preview" : "Open \(attachment.name)"
        )
    }

    private static func slowRow(_ item: TestResultCase) -> TestSlowRowModel {
        TestSlowRowModel(
            id: item.identifier,
            title: item.title,
            durationText: DurationFormat.text(item.duration ?? 0),
            path: item.path,
            line: item.line
        )
    }
}
