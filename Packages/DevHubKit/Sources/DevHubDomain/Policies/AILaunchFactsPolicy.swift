import Foundation

package enum AILaunchFactsPolicy {
    package static func render(_ facts: AILaunchFacts, omitting: Set<AIAttachmentKind>) -> AILaunchFactsText {
        switch facts {
        case .none:
            return AILaunchFactsText(text: "", blocks: [:])
        case let .text(text):
            return AILaunchFactsText(text: text, blocks: [:])
        case let .build(scheme, checkoutName, issues):
            return build(scheme: scheme, checkoutName: checkoutName, issues: omitting.contains(.issues) ? [] : issues)
        case let .tests(facts):
            return tests(facts, omitting: omitting)
        case let .crash(report, checkoutName):
            return crash(report, checkoutName: checkoutName)
        case let .reviewThreads(facts):
            return reviewThreads(facts, omitting: omitting)
        }
    }

    package static func issueSummary(_ issues: [BuildIssue]) -> String {
        let errors = issues.filter { $0.severity == .error }.count
        let warnings = issues.filter { $0.severity == .warning }.count
        var parts = [counted(errors, "error", "errors")]
        if warnings > 0 {
            parts.append(counted(warnings, "warning", "warnings"))
        }
        return parts.joined(separator: ", ")
    }

    package static func summary(_ facts: AILaunchFacts) -> String {
        switch facts {
        case .none, .text:
            return ""
        case let .build(_, _, issues):
            return issueSummary(issues)
        case let .tests(facts):
            var parts = [counted(facts.failures.count, "failed test", "failed tests")]
            if facts.issues.isEmpty == false {
                parts.append(issueSummary(facts.issues))
            }
            return parts.joined(separator: ", ")
        case let .crash(report, _):
            return CrashReportPolicy.exception(of: report) ?? report.processName
        case let .reviewThreads(facts):
            return counted(facts.threads.count, "open thread", "open threads")
        }
    }

    private static func build(scheme: String, checkoutName: String, issues: [BuildIssue]) -> AILaunchFactsText {
        let errors = issueLines(issues)
        var lines = [
            "# Build errors of \(scheme) in \(checkoutName)",
            "",
            "The build of \(scheme) failed with \(counted(issues.filter { $0.severity == .error }.count, "error", "errors")).",
        ]
        if errors.isEmpty == false {
            lines += [""] + errors
        }
        return AILaunchFactsText(text: lines.joined(separator: "\n"), blocks: ["errors": errors.joined(separator: "\n")])
    }

    private static func tests(_ facts: AILaunchTestFacts, omitting: Set<AIAttachmentKind>) -> AILaunchFactsText {
        var lines = [
            "# Failed tests of \(facts.scheme) in \(facts.checkoutName)",
            "",
            "The run gave \(facts.passed) passed, \(facts.failed) failed and \(facts.skipped) skipped tests.",
        ]
        var failures: [String] = []
        if omitting.contains(.failedTests) == false, facts.failures.isEmpty == false {
            for (offset, failure) in facts.failures.prefix(AIAttachmentPolicy.failedTestLimit).enumerated() {
                failures += block(failure, number: offset + 1)
            }
            if facts.failures.count > AIAttachmentPolicy.failedTestLimit {
                failures.append("And \(facts.failures.count - AIAttachmentPolicy.failedTestLimit) more failed tests.")
            }
            lines += ["", "## Failed tests", ""] + failures
        }
        let errors = omitting.contains(.issues) ? [] : issueLines(facts.issues)
        if errors.isEmpty == false {
            lines += [""] + errors
        }
        return AILaunchFactsText(text: lines.joined(separator: "\n"), blocks: ["failures": failures.joined(separator: "\n"), "errors": errors.joined(separator: "\n")])
    }

    private static func crash(_ report: CrashReport, checkoutName: String) -> AILaunchFactsText {
        var lines = [
            "# Crash of \(report.processName) in \(checkoutName)",
            "",
            "The app \(report.bundleID ?? report.processName)\(report.appVersion.map { " \($0)" } ?? "") crashed on a simulator.",
            "",
            "- Exception: \(CrashReportPolicy.exception(of: report) ?? "unknown")\(report.subtype.map { ", \($0)" } ?? "")",
            "- Report: \(report.path)",
        ]
        if report.messages.isEmpty == false {
            lines += ["", "## Messages", ""]
            lines += report.messages.map { "    " + $0 }
        }
        lines += ["", "## Crashed thread", ""]
        lines += report.frames.prefix(20).enumerated().map { index, frame in
            let place = CrashReportPolicy.place(of: frame).map { " at \($0)" } ?? ""
            return "\(index). \(frame.image) \(frame.symbol ?? "?")\(place)\(frame.isApp ? " (app)" : "")"
        }
        return AILaunchFactsText(text: lines.joined(separator: "\n"), blocks: [:])
    }

    private static func reviewThreads(_ facts: AILaunchReviewFacts, omitting: Set<AIAttachmentKind>) -> AILaunchFactsText {
        var lines = [
            "# Review threads of \(facts.reference): \(facts.title)",
            "",
            "Branch `\(facts.sourceBranch)` into `\(facts.targetBranch)`." + (facts.url.map { " Review page: \($0)" } ?? ""),
            "",
            "Reviewers left \(counted(facts.threads.count, "open thread", "open threads")). Each one is below.",
            "",
        ]
        var threads: [String] = []
        for (offset, thread) in facts.threads.enumerated() {
            threads += block(thread, number: offset + 1)
        }
        lines += threads
        let text = lines.joined(separator: "\n").trimmingCharacters(in: .newlines)
        return AILaunchFactsText(text: text, blocks: ["threads": threads.joined(separator: "\n").trimmingCharacters(in: .newlines)])
    }

    private static func block(_ failure: TestFailure, number: Int) -> [String] {
        var title = "### Failure \(number)"
        if let test = failure.test {
            title += ": `\(test)`"
        }
        if let file = failure.file {
            title += " (`\(file)" + (failure.line.map { ":\($0)" } ?? "") + "`)"
        }
        return [title, "", quoted(failure.message), ""]
    }

    private static func block(_ thread: ReviewThread, number: Int) -> [String] {
        var lines = ["## Thread \(number)" + location(thread), "", "**\(thread.author)**:", "", quoted(thread.body), ""]
        for reply in thread.replies {
            lines += ["**\(reply.author)** replied:", "", quoted(reply.body), ""]
        }
        return lines
    }

    private static func location(_ thread: ReviewThread) -> String {
        guard let path = thread.filePath else { return " (general comment)" }
        guard let line = thread.line else { return ": `\(path)`" }
        return ": `\(path):\(line)`" + (thread.isOnOldLine ? " (a removed line)" : "")
    }

    private static func issueLines(_ issues: [BuildIssue]) -> [String] {
        let errors = issues.filter { $0.severity == .error }
        let warnings = issues.filter { $0.severity == .warning }
        var lines: [String] = []
        if errors.isEmpty == false {
            lines += ["## Compiler errors", ""] + AIAttachmentPolicy.limitedLines(errors.map(line), limit: AIAttachmentPolicy.issueLineLimit) + [""]
        }
        if warnings.isEmpty == false {
            lines += ["## Warnings (fix only when they touch the errors above)", ""] + AIAttachmentPolicy.limitedLines(warnings.map(line), limit: AIAttachmentPolicy.issueLineLimit) + [""]
        }
        while lines.last == "" {
            lines.removeLast()
        }
        return lines
    }

    private static func line(_ issue: BuildIssue) -> String {
        guard let path = issue.path else { return "- \(issue.message)" }
        return "- `\(path)" + (issue.line.map { ":\($0)" } ?? "") + "`: \(issue.message)"
    }

    private static func quoted(_ text: String) -> String {
        text.split(separator: "\n", omittingEmptySubsequences: false).map { "> \($0)" }.joined(separator: "\n")
    }

    private static func counted(_ count: Int, _ singular: String, _ plural: String) -> String {
        "\(count) \(count == 1 ? singular : plural)"
    }
}
