import Foundation
import DevHubDomain
import DevHubUI

enum PullRequestDetailsAttentionMapper {

    struct Input {
        var summary: PullRequestSummary
        var username: String?
        var threadCount: Int
        var failedJobCount: Int
        var ciNotice: PullRequestDetailsModel.CINotice?
        var reviewNotice: PullRequestDetailsModel.ReviewNotice?
        var checksLaunch: AILaunchRequest?
        var threadsLaunch: AILaunchRequest?
    }

    static func attention(for input: Input, words: CodeHostWords) -> PullRequestDetailsAttention? {
        var items: [PullRequestDetailsAttention.Item] = []
        if input.failedJobCount > 0 {
            let text = CountText.count(input.failedJobCount, "failed \(words.job)", "failed \(words.job)s")
            items.append(PullRequestDetailsAttention.Item(id: "checks", text: text, systemImage: "xmark.circle.fill", tint: .red, hint: "\(text) in the \(words.checks) of the last commit. Click to show them.", anchor: .checks))
        }
        if input.summary.changesRequestedBy.isEmpty == false {
            let names = input.summary.changesRequestedBy.map { $0 == input.username ? "you" : $0 }
            items.append(PullRequestDetailsAttention.Item(id: "changes", text: "changes requested by \(names.joined(separator: ", "))", systemImage: "exclamationmark.bubble", tint: .red, hint: "A review asks for changes before this \(words.request) can merge. Click to show the review.", anchor: .overview))
        }
        if input.threadCount > 0 {
            let text = CountText.count(input.threadCount, "open thread", "open threads")
            items.append(PullRequestDetailsAttention.Item(id: "threads", text: text, systemImage: "bubble.left.and.bubble.right", tint: .orange, hint: "\(text) wait for an answer. Click to show the conversation.", anchor: .conversation))
        }
        if let notice = input.ciNotice {
            items.append(PullRequestDetailsAttention.Item(id: "ci", text: "CircleCI tool not ready", systemImage: "wrench.and.screwdriver", tint: .orange, hint: notice.text, anchor: .checks))
        }
        if let notice = input.reviewNotice, notice.tint == .orange {
            items.append(PullRequestDetailsAttention.Item(id: "review", text: notice.text, systemImage: notice.icon, tint: .orange, hint: notice.hint, anchor: .files))
        }
        guard items.isEmpty == false else { return nil }
        return PullRequestDetailsAttention(items: items, launch: input.checksLaunch ?? input.threadsLaunch)
    }
}
