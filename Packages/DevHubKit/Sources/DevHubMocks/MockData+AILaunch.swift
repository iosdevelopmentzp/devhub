import Foundation
import DevHubDomain

package extension MockData {
    static let buildIssues: [BuildIssue] = [
        BuildIssue(severity: .error, path: "ExampleUI/Calls/CallPresenter.swift", line: 42, column: 9, message: "Cannot find 'isPaid' in scope"),
        BuildIssue(severity: .error, path: "ExampleUI/Calls/CallView.swift", line: 88, column: 17, message: "Value of type 'CallState' has no member 'price'"),
        BuildIssue(severity: .error, path: "ExampleCore/Payments/PaymentSheet.swift", line: 12, column: 5, message: "Missing return in instance method expected to return 'Bool'"),
        BuildIssue(severity: .warning, path: "ExampleUI/Calls/CallView.swift", line: 120, column: 9, message: "Variable 'unused' was never used"),
    ]

    static let buildLog: [String] = (1...1_240).map { index in
        index % 200 == 0 ? "error: build step \(index) failed" : "CompileSwift normal arm64 ExampleUI/Calls/File\(index).swift"
    }

    static let aiSessionFolders: [AISessionFolder] = [
        AISessionFolder(path: "~/.devhub/sessions/example-app/2026-12-05-101500-buildErrors-a1b2c3", createdAt: ago(hours: 2), bytes: 182_000),
        AISessionFolder(path: "~/.devhub/sessions/example-app/2026-12-01-091000-reviewThreads-d4e5f6", createdAt: ago(days: 4), bytes: 12_000),
    ]

    static var aiLaunchBuildErrors: AILaunchRequest {
        let main = worktrees.first { $0.kind == .main } ?? worktrees[0]
        let branch = main.branch ?? "main"
        return AILaunchRequest(
            touchpoint: .buildErrors,
            problemKey: "build-example",
            subject: branch,
            count: buildIssues.filter { $0.severity == .error }.count,
            checkout: .path(main.path),
            facts: .build(scheme: "ExampleApp", checkoutName: main.path, issues: buildIssues),
            attachments: [AIAttachment(kind: .buildLog, title: "build log", fileName: "build.log", content: .lines(buildLog))],
            values: ["scheme": "ExampleApp", "branch": branch, "checkout_path": main.path]
        )
    }

    static var aiLaunchReviewThreads: AILaunchRequest {
        let summary = pullRequests[0]
        let threads = pullRequestDetails.threads
        return AILaunchRequest(
            touchpoint: .reviewThreads,
            problemKey: "pr-\(summary.iid)-threads",
            subject: "!\(summary.iid)",
            count: threads.count,
            checkout: .branch(summary.sourceBranch),
            facts: .reviewThreads(AILaunchReviewFacts(reference: "!\(summary.iid)", title: summary.title, sourceBranch: summary.sourceBranch, targetBranch: summary.targetBranch, url: summary.webURL?.absoluteString, threads: threads)),
            attachments: summary.webURL.map { [AIAttachment(kind: .links, title: "merge request", fileName: "request", content: .link($0.absoluteString))] } ?? [],
            values: ["pr": "!\(summary.iid)", "pr_number": "\(summary.iid)", "pr_title": summary.title, "pr_url": summary.webURL?.absoluteString ?? "", "branch": summary.sourceBranch, "base_branch": summary.targetBranch]
        )
    }
}
