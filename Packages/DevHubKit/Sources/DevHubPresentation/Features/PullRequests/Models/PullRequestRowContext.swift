import Foundation
import DevHubDomain

struct PullRequestRowContext {
    var username: String?
    var reviewTeams: [String] = []
    var reviewQueue = ReviewQueueRule.open
    var scope: PullRequestScope
    var seenAt: Date?
    var now: Date
    var isMainCheckoutClean: Bool
    var ticket: TicketSettings
    var words: CodeHostWords
    var staleDays: Int
    var hiddenFiles: [String]
    var fileGroups: [PullRequestFileGroup] = []
    var diffLayout = DiffLayout.unified
    var syntaxColors = true
    var watchedIDs: Set<Int>
    var subscriptionChanges: [Int: Bool] = [:]
    var onHoldJobs: [Int: [String]] = [:]
    var people: [String] = []
    var teams: [String] = []
    var busyPeopleIDs: Set<Int> = []
    var explanations: [Int: String] = [:]
    var explainingIDs: Set<Int> = []
    var aiProvider = AIProvider.claude
    var details: [Int: PullRequestDetails] = [:]
    var reviewThreadsTool: AIProvider? = .claude

    var reviewer: ReviewerIdentity? {
        username.map { ReviewerIdentity(username: $0, teams: reviewTeams, rule: reviewQueue) }
    }
}
