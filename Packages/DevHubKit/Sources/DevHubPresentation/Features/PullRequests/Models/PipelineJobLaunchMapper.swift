import Foundation
import DevHubDomain
import DevHubUI

enum PipelineJobLaunchMapper {
    static let checksJobLimit = 5

    static func attaching(to groups: [PipelineJobGroupModel], summary: PullRequestSummary, words: CodeHostWords) -> [PipelineJobGroupModel] {
        guard summary.state == .opened else { return groups }
        return groups.map { group in
            var group = group
            group.jobs = group.jobs.map { job in
                var job = job
                job.launch = isLaunchable(job) ? request(for: job, stage: group.title, summary: summary, words: words) : nil
                return job
            }
            return group
        }
    }

    static func isLaunchable(_ job: PipelineJobRowModel) -> Bool {
        job.status == .failed && job.allowedToFailText == nil && job.isBusy == false
    }

    static func request(for job: PipelineJobRowModel, stage: String?, summary: PullRequestSummary, words: CodeHostWords) -> AILaunchRequest {
        let reference = words.reference(summary.iid)
        var values = values(summary: summary, reference: reference)
        values["job"] = job.title
        values["step"] = failedStep(of: job) ?? job.failureText ?? ""
        values["stage"] = stage ?? ""
        return AILaunchRequest(
            touchpoint: .ciJob,
            problemKey: AILaunchProblemKeyPolicy.key(["\(summary.iid)", job.id, job.failureText ?? ""] + job.failedTests.map(\.id)),
            subject: reference,
            checkout: .branch(summary.sourceBranch),
            facts: .text(factsText(for: [(job, stage)], summary: summary, reference: reference, words: words)),
            attachments: attachments(for: job, includesArtifacts: true),
            values: values
        )
    }

    static func checksRequest(groups: [PipelineJobGroupModel], links: [PullRequestDetailsModel.JobLink], summary: PullRequestSummary, words: CodeHostWords) -> AILaunchRequest? {
        guard summary.state == .opened else { return nil }
        let reference = words.reference(summary.iid)
        let failed = groups.flatMap { group in group.jobs.filter(isLaunchable).map { ($0, group.title) } }
        if failed.isEmpty, links.isEmpty == false {
            return linksRequest(links, summary: summary, reference: reference, words: words)
        }
        guard failed.isEmpty == false else { return nil }
        let shown = Array(failed.prefix(checksJobLimit))
        return AILaunchRequest(
            touchpoint: .ciChecks,
            problemKey: AILaunchProblemKeyPolicy.key(["\(summary.iid)"] + failed.map { $0.0.id + ":" + ($0.0.failureText ?? "") }),
            subject: reference,
            count: failed.count,
            checkout: .branch(summary.sourceBranch),
            facts: .text(factsText(for: shown, summary: summary, reference: reference, words: words)),
            attachments: shown.flatMap { attachments(for: $0.0, includesArtifacts: false) },
            values: values(summary: summary, reference: reference)
        )
    }

    private static func linksRequest(_ links: [PullRequestDetailsModel.JobLink], summary: PullRequestSummary, reference: String, words: CodeHostWords) -> AILaunchRequest {
        let shown = Array(links.prefix(checksJobLimit))
        let lines = header(summary: summary, reference: reference, words: words) + shown.map { link in
            "- \(link.title)" + (link.url.map { ": \($0.absoluteString)" } ?? "")
        }
        return AILaunchRequest(
            touchpoint: .ciChecks,
            problemKey: AILaunchProblemKeyPolicy.key(["\(summary.iid)"] + links.map(\.title)),
            subject: reference,
            count: links.count,
            checkout: .branch(summary.sourceBranch),
            facts: .text(lines.joined(separator: "\n")),
            attachments: shown.compactMap { link in
                link.url.map { AIAttachment(kind: .links, title: link.title, fileName: fileName(link.title), content: .link($0.absoluteString)) }
            },
            values: values(summary: summary, reference: reference)
        )
    }

    private static func factsText(for jobs: [(PipelineJobRowModel, String?)], summary: PullRequestSummary, reference: String, words: CodeHostWords) -> String {
        var lines = header(summary: summary, reference: reference, words: words)
        for (job, stage) in jobs {
            lines += ["## \(job.title)", ""]
            if let stage {
                lines.append("- Stage: \(stage)")
            }
            if let failure = failedStep(of: job) ?? job.failureText {
                lines.append("- Failed: \(failure)")
            }
            if let flaky = job.flakyTag {
                lines.append("- Flaky: \(flaky.text)")
            }
            if let url = job.url {
                lines.append("- Job page: \(url.absoluteString)")
            }
            for test in job.failedTests {
                lines += ["", "### `\(test.title)`" + (test.flakyText.map { " (\($0))" } ?? "")]
                if let message = test.message {
                    lines += ["", message.split(separator: "\n", omittingEmptySubsequences: false).map { "> \($0)" }.joined(separator: "\n")]
                }
            }
            lines.append("")
        }
        return lines.joined(separator: "\n").trimmingCharacters(in: .newlines)
    }

    private static func header(summary: PullRequestSummary, reference: String, words: CodeHostWords) -> [String] {
        [
            "# Failed \(words.checks) of \(reference): \(summary.title)",
            "",
            "Branch `\(summary.sourceBranch)` into `\(summary.targetBranch)`." + (summary.webURL.map { " Review page: \($0.absoluteString)" } ?? ""),
            "",
        ]
    }

    private static func failedStep(of job: PipelineJobRowModel) -> String? {
        guard let step = job.steps.first(where: { $0.exitText != nil || $0.tint == .red }) else { return nil }
        return step.exitText.map { "\(step.title) (\($0))" } ?? step.title
    }

    private static func attachments(for job: PipelineJobRowModel, includesArtifacts: Bool) -> [AIAttachment] {
        var attachments: [AIAttachment] = []
        if case .loaded(let text)? = job.log, text.isEmpty == false {
            attachments.append(AIAttachment(kind: .jobLog, title: "log of \(job.title)", fileName: "\(fileName(job.title)).log", content: .text(text)))
        }
        if let url = job.url {
            attachments.append(AIAttachment(kind: .links, title: job.title, fileName: fileName(job.title), content: .link(url.absoluteString)))
        }
        if includesArtifacts, case .loaded(let rows)? = job.artifacts {
            attachments += rows.compactMap { row in
                row.url.map { AIAttachment(kind: .ciArtifacts, title: row.path, fileName: "artifacts/\(row.path)", content: .link($0.absoluteString)) }
            }
        }
        return attachments
    }

    private static func values(summary: PullRequestSummary, reference: String) -> [String: String] {
        [
            "pr": reference,
            "pr_number": "\(summary.iid)",
            "pr_title": summary.title,
            "pr_url": summary.webURL?.absoluteString ?? "",
            "branch": summary.sourceBranch,
            "base_branch": summary.targetBranch,
        ]
    }

    private static func fileName(_ title: String) -> String {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-_."))
        let name = String(title.unicodeScalars.map { allowed.contains($0) ? Character($0) : "-" })
        return name.isEmpty ? "job" : name
    }
}
