import Foundation
import DevHubDomain

enum PullRequestDetailsAnchorMapper {

    static func chips(threadCount: Int, hasChecks: Bool, fileCount: Int, words: CodeHostWords) -> [PullRequestDetailsAnchorChip] {
        var chips = [
            PullRequestDetailsAnchorChip(id: .overview, title: "Overview", count: nil, hint: "Scroll to the description and the review"),
            PullRequestDetailsAnchorChip(id: .conversation, title: "Conversation", count: threadCount > 0 ? "\(threadCount)" : nil, hint: "Scroll to the threads and the comment box"),
        ]
        if hasChecks {
            chips.append(PullRequestDetailsAnchorChip(id: .checks, title: words.checksTitle, count: nil, hint: "Scroll to the \(words.checks)"))
        }
        chips.append(PullRequestDetailsAnchorChip(id: .files, title: "Files", count: "\(fileCount)", hint: "Scroll to the changed files"))
        return chips
    }
}
