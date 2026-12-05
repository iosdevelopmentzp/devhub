import Foundation
import DevHubDomain
import DevHubUI

enum TodayCardMapper {
    static let emptyTitle = "Nothing waits for you"
    static let panelLimit = 3
    static let windowLimit = 4

    static func list(_ items: [TodayItemModel], isWindow: Bool, showsAll: Bool) -> TodayListModel {
        let limit = isWindow ? windowLimit : panelLimit
        guard items.count > limit else { return TodayListModel(rows: items, toggleTitle: nil) }
        guard showsAll == false else { return TodayListModel(rows: items, toggleTitle: "Show Less") }
        return TodayListModel(rows: Array(items.prefix(limit)), toggleTitle: "Show All (\(items.count))")
    }

    static func items(
        reviewCount: Int,
        openRequests: [PullRequestSummary],
        username: String?,
        onHold: [Int: [String]],
        baseBranchFailure: BaseBranchCIFailure?,
        worktrees: [Worktree],
        simulators: [Simulator],
        words: CodeHostWords
    ) -> [TodayItemModel] {
        [
            reviewItem(reviewCount, words: words),
            failedItem(openRequests, username: username, words: words),
            approvalItem(onHold, words: words),
            baseBranchItem(baseBranchFailure),
            worktreesItem(worktrees),
            simulatorsItem(simulators),
        ].compactMap { $0 }
    }

    private static func reviewItem(_ count: Int, words: CodeHostWords) -> TodayItemModel? {
        guard count > 0 else { return nil }
        return TodayItemModel(
            id: "review",
            icon: "eye.fill",
            tint: .blue,
            title: "\(CountText.count(count, words.request, words.requests)) \(count == 1 ? "waits" : "wait") for your review",
            detail: nil,
            target: .pullRequests(.reviewing)
        )
    }

    private static func failedItem(_ requests: [PullRequestSummary], username: String?, words: CodeHostWords) -> TodayItemModel? {
        guard let username else { return nil }
        let failed = requests
            .filter { $0.author == username && $0.pipeline?.status == .failed }
            .sorted { $0.iid > $1.iid }
        guard let first = failed.first else { return nil }
        if failed.count == 1 {
            return TodayItemModel(
                id: "failed",
                icon: "xmark.octagon.fill",
                tint: .red,
                title: "\(words.reference(first.iid)) \(first.title)",
                detail: "Your \(words.request): \(words.checks) failed",
                target: .pullRequest(first.iid)
            )
        }
        return TodayItemModel(
            id: "failed",
            icon: "xmark.octagon.fill",
            tint: .red,
            title: "\(failed.count) of your \(words.requests): \(words.checks) failed",
            detail: failed.prefix(3).map { words.reference($0.iid) }.joined(separator: ", "),
            target: .pullRequests(.mine)
        )
    }

    private static func approvalItem(_ onHold: [Int: [String]], words: CodeHostWords) -> TodayItemModel? {
        let waiting = onHold.filter { $0.value.isEmpty == false }.keys.sorted(by: >)
        guard let first = waiting.first else { return nil }
        if waiting.count == 1 {
            let jobs = onHold[first] ?? []
            return TodayItemModel(
                id: "approval",
                icon: "hand.raised.fill",
                tint: .orange,
                title: "\(jobs.joined(separator: ", ")) of \(words.reference(first)) \(jobs.count == 1 ? "waits" : "wait") for your approval",
                detail: "Your \(words.request): CircleCI holds the workflow",
                target: .pullRequest(first)
            )
        }
        return TodayItemModel(
            id: "approval",
            icon: "hand.raised.fill",
            tint: .orange,
            title: "\(waiting.count) of your \(words.requests) wait for your approval",
            detail: waiting.prefix(3).map { words.reference($0) }.joined(separator: ", "),
            target: .pullRequests(.mine)
        )
    }

    private static func baseBranchItem(_ failure: BaseBranchCIFailure?) -> TodayItemModel? {
        guard let failure else { return nil }
        return TodayItemModel(
            id: "baseBranch",
            icon: "xmark.octagon.fill",
            tint: .red,
            title: failure.title,
            detail: failure.subject,
            target: .git
        )
    }

    private static func worktreesItem(_ worktrees: [Worktree]) -> TodayItemModel? {
        let finished = worktrees.filter(WorktreeCleanupPolicy.isSafeToClean)
        guard finished.isEmpty == false else { return nil }
        return TodayItemModel(
            id: "worktrees",
            icon: "checkmark.rectangle.stack.fill",
            tint: .purple,
            title: "\(CountText.count(finished.count, "finished worktree")) can be cleaned up",
            detail: finished.prefix(3).map { $0.branch ?? $0.path }.joined(separator: ", "),
            target: .worktrees
        )
    }

    private static func simulatorsItem(_ simulators: [Simulator]) -> TodayItemModel? {
        let booted = simulators.filter { $0.state == .booted && $0.isPhysical == false }
        guard booted.isEmpty == false else { return nil }
        return TodayItemModel(
            id: "simulators",
            icon: "iphone",
            tint: .green,
            title: "\(CountText.count(booted.count, "simulator")) booted",
            detail: booted.prefix(3).map(\.name).joined(separator: ", "),
            target: .simulators
        )
    }
}
