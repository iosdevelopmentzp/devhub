import Foundation
import DevHubDomain

enum ReviewThreadLaunchMapper {
    static let linesBefore = 5
    static let linesAfter = 2

    static func request(for thread: ReviewThread, diffLines: [String], noteURL: URL?, summary: PullRequestSummary, words: CodeHostWords) -> AILaunchRequest {
        let reference = words.reference(summary.iid)
        let url = summary.webURL?.absoluteString
        var attachments: [AIAttachment] = []
        if diffLines.isEmpty == false {
            attachments.append(AIAttachment(kind: .diffLines, title: "diff lines of \(place(of: thread) ?? "the thread")", fileName: "thread.diff", content: .lines(diffLines)))
        }
        if let link = (noteURL ?? summary.webURL)?.absoluteString {
            attachments.append(AIAttachment(kind: .links, title: "comment", fileName: "comment", content: .link(link)))
        }
        var values = [
            "pr": reference,
            "pr_number": "\(summary.iid)",
            "pr_title": summary.title,
            "pr_url": url ?? "",
            "branch": summary.sourceBranch,
            "base_branch": summary.targetBranch,
            "file": thread.filePath ?? "",
            "line": thread.line.map { "\($0)" } ?? "",
        ]
        if let noteURL {
            values["comment_url"] = noteURL.absoluteString
        }
        return AILaunchRequest(
            touchpoint: .reviewThread,
            problemKey: AILaunchProblemKeyPolicy.key(["\(summary.iid)", thread.id, "\(thread.replies.count)"]),
            subject: reference,
            checkout: .branch(summary.sourceBranch),
            facts: .reviewThreads(AILaunchReviewFacts(reference: reference, title: summary.title, sourceBranch: summary.sourceBranch, targetBranch: summary.targetBranch, url: url, threads: [thread])),
            attachments: attachments,
            values: values
        )
    }

    static func diffLines(at index: Int, in lines: [String]) -> [String] {
        guard lines.indices.contains(index) else { return [] }
        var start = index
        while start > 0, index - start < linesBefore, lines[start].hasPrefix("@@") == false {
            start -= 1
        }
        var end = index
        while end + 1 < lines.count, end - index < linesAfter, lines[end + 1].hasPrefix("@@") == false {
            end += 1
        }
        return Array(lines[start...end])
    }

    private static func place(of thread: ReviewThread) -> String? {
        guard let path = thread.filePath else { return nil }
        return thread.line.map { "\(path):\($0)" } ?? path
    }
}
