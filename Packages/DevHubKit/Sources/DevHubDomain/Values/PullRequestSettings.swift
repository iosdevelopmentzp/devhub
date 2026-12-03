import Foundation

package struct PullRequestSettings: Hashable, Sendable {
    package var targets: [String]?
    package var template: String?
    package var staleDays: Int
    package var hiddenFiles: [String]
    package var fileGroups: [PullRequestFileGroup] = []
    package var isDraft: Bool
    package var deleteSourceBranch: Bool
    package var squash: Bool
    package var aiCommands: [AIProvider: String]
    package var aiTextCommands: [AIProvider: String] = [:]
    package var reviewQueue: ReviewQueueRule = .open
    package var pageSize: Int = GitSettingsPolicy.defaultPageSize

    package init(targets: [String]?, template: String?, staleDays: Int, hiddenFiles: [String], fileGroups: [PullRequestFileGroup] = [], isDraft: Bool, deleteSourceBranch: Bool, squash: Bool, aiCommands: [AIProvider: String], aiTextCommands: [AIProvider: String] = [:], reviewQueue: ReviewQueueRule = .open, pageSize: Int = GitSettingsPolicy.defaultPageSize) {
        self.targets = targets
        self.template = template
        self.staleDays = staleDays
        self.hiddenFiles = hiddenFiles
        self.fileGroups = fileGroups
        self.isDraft = isDraft
        self.deleteSourceBranch = deleteSourceBranch
        self.squash = squash
        self.aiCommands = aiCommands
        self.aiTextCommands = aiTextCommands
        self.reviewQueue = reviewQueue
        self.pageSize = pageSize
    }
}
