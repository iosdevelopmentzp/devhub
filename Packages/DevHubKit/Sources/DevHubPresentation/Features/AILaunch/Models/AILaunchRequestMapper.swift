import Foundation
import DevHubDomain

enum AILaunchRequestMapper {
    static func build(scheme: String, checkoutPath: String, branch: String?, issues: [BuildIssue], log: [String]) -> AILaunchRequest {
        let errors = issues.filter { $0.severity == .error }.count
        return AILaunchRequest(
            touchpoint: .buildErrors,
            problemKey: AILaunchProblemKeyPolicy.key([scheme, checkoutPath] + issues.map(issueKey)),
            subject: branch ?? (checkoutPath as NSString).lastPathComponent,
            count: errors,
            checkout: .path(checkoutPath),
            facts: .build(scheme: scheme, checkoutName: checkoutPath.abbreviatingHome, issues: issues),
            attachments: log.isEmpty ? [] : [AIAttachment(kind: .buildLog, title: "build log", fileName: "build.log", content: .lines(log))],
            values: values(scheme: scheme, branch: branch, checkoutPath: checkoutPath)
        )
    }

    static func tests(run: TestRun, worktree: Worktree) -> AILaunchRequest {
        let pictures = run.attachments.filter { $0.isAssociatedWithFailure && $0.isImage }
        var attachments: [AIAttachment] = []
        if let bundle = run.resultBundlePath {
            attachments.append(AIAttachment(kind: .resultBundle, title: "result bundle", fileName: "result.xcresult", content: .file(bundle)))
        }
        attachments += pictures.enumerated().map { index, picture in
            AIAttachment(kind: .testPictures, title: "picture: \(picture.name)", fileName: "attachments/\(index + 1)-\((picture.path as NSString).lastPathComponent)", content: .file(picture.path))
        }
        let facts = AILaunchTestFacts(scheme: run.scheme, checkoutName: worktree.displayName, passed: run.passed, failed: run.failed, skipped: run.skipped, failures: run.failures, issues: run.issues)
        return AILaunchRequest(
            touchpoint: .failedTests,
            problemKey: AILaunchProblemKeyPolicy.key([run.scheme, worktree.path] + run.failures.map { ($0.test ?? "") + ":" + $0.message } + run.issues.map(issueKey)),
            subject: worktree.displayName,
            count: max(run.failures.count, run.failed),
            checkout: .path(worktree.path),
            facts: .tests(facts),
            attachments: attachments,
            values: values(scheme: run.scheme, branch: worktree.branch, checkoutPath: worktree.path).merging(["worktree_path": worktree.path]) { current, _ in current }
        )
    }

    static func crash(_ report: CrashReport, checkoutPath: String, branch: String?) -> AILaunchRequest {
        var values = values(scheme: nil, branch: branch, checkoutPath: checkoutPath)
        values["bundle_id"] = report.bundleID ?? ""
        return AILaunchRequest(
            touchpoint: .crash,
            problemKey: AILaunchProblemKeyPolicy.key([report.path]),
            subject: report.processName,
            checkout: .path(checkoutPath),
            facts: .crash(report, checkoutName: checkoutPath.abbreviatingHome),
            attachments: [AIAttachment(kind: .crashReport, title: "crash report", fileName: "crash.ips", content: .file(report.path))],
            values: values
        )
    }

    static func reviewThreads(_ summary: PullRequestSummary, threads: [ReviewThread], reference: String, noun: String) -> AILaunchRequest {
        let url = summary.webURL?.absoluteString
        return AILaunchRequest(
            touchpoint: .reviewThreads,
            problemKey: AILaunchProblemKeyPolicy.key(["\(summary.iid)"] + threads.map { "\($0.id):\($0.replies.count)" }),
            subject: reference,
            count: threads.count,
            checkout: .branch(summary.sourceBranch),
            facts: .reviewThreads(AILaunchReviewFacts(reference: reference, title: summary.title, sourceBranch: summary.sourceBranch, targetBranch: summary.targetBranch, url: url, threads: threads)),
            attachments: url.map { [AIAttachment(kind: .links, title: noun, fileName: "request", content: .link($0))] } ?? [],
            values: [
                "pr": reference,
                "pr_number": "\(summary.iid)",
                "pr_title": summary.title,
                "pr_url": url ?? "",
                "branch": summary.sourceBranch,
                "base_branch": summary.targetBranch,
            ]
        )
    }

    static func session(path: String, branch: String?) -> AILaunchRequest {
        AILaunchRequest(
            touchpoint: .session,
            problemKey: AILaunchProblemKeyPolicy.key([path]),
            subject: branch ?? (path as NSString).lastPathComponent,
            checkout: .path(path),
            values: values(scheme: nil, branch: branch, checkoutPath: path)
        )
    }

    static func action(title: String, prompt: String, folder: String, branch: String?, actionID: String, values: [String: String]) -> AILaunchRequest {
        AILaunchRequest(
            touchpoint: .session,
            problemKey: AILaunchProblemKeyPolicy.key(["action", actionID, prompt]),
            subject: branch ?? (folder as NSString).lastPathComponent,
            checkout: .path(folder),
            facts: .none,
            values: values,
            label: title
        )
    }

    private static func values(scheme: String?, branch: String?, checkoutPath: String) -> [String: String] {
        var values = ["checkout_path": checkoutPath]
        if let scheme {
            values["scheme"] = scheme
        }
        if let branch {
            values["branch"] = branch
        }
        return values
    }

    private static func issueKey(_ issue: BuildIssue) -> String {
        "\(issue.path ?? ""):\(issue.line ?? 0):\(issue.message)"
    }
}
