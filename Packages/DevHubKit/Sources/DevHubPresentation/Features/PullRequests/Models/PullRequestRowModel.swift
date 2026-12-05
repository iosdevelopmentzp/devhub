import Foundation
import DevHubDomain
import DevHubUI

struct PullRequestRowModel: Identifiable, Equatable {
    let id: PullRequestSummary.ID
    var reference: String
    var title: String
    var icon: String
    var iconTint: Tint
    var iconHint: String
    var isNew: Bool
    var avatarName: String
    var stateTag: TagModel?
    var ticket: TicketModel?
    var linkText: String
    var author: String
    var authorTint: Tint?
    var authorHint: String
    var sourceBranch: String
    var targetBranch: String
    var dateText: String?
    var dateHint: String?
    var statsText: String?
    var sizeText: String?
    var status: PullRequestStatusColumnModel
    var tags: [TagModel]
    var facts: [TagModel]
    var pipelineTag: TagModel?
    var pipelineURL: URL?
    var labelTags: [TagModel]
    var usesPlainTags: Bool
    var webURL: URL?
    var canCheckOut: Bool
    var canCreateWorktree: Bool
    var canSwitchBranch: Bool
    var worktreePath: String?
    var canFixThreads: Bool
    var openThreadCount: Int
    var threadsMenu: PullRequestRowThreadsMenu?
    var isWatched: Bool
    var watchTitle: String?
    var watchIcon: String
    var subscriptionTitle: String?
    var subscriptionIcon: String
    var subscribes: Bool
    var primaryActions: [PullRequestActionModel]
    var prominentAction: PullRequestActionModel.Kind?
    var actions: [PullRequestActionModel]
    var mergeTitle: String
    var autoMergeTitle: String
    var squashByDefault: Bool
    var removeSourceBranchByDefault: Bool
    var isBusy: Bool
    var isExpanded: Bool
    var configActions: [ConfigActionItemModel]

    var hasTags: Bool {
        pipelineTag != nil || hasTagLine
    }

    var hasTagLine: Bool {
        ticket != nil || tags.isEmpty == false || facts.isEmpty == false || labelTags.isEmpty == false
    }

    static let preview = PullRequestRowModel(
        id: 1842,
        reference: "!1842",
        title: "ABC-2324: Paid call payment",
        icon: "arrow.triangle.pull",
        iconTint: .blue,
        iconHint: "Open",
        isNew: true,
        avatarName: "sam",
        stateTag: nil,
        ticket: .preview,
        linkText: "!1842 ABC-2324: Paid call payment\nhttps://gitlab.com/example/app/-/merge_requests/1842",
        author: "sam",
        authorTint: nil,
        authorHint: "Opened by sam",
        sourceBranch: "feature/ABC-2324-paid-call",
        targetBranch: "dev",
        dateText: "updated 12 min ago",
        dateHint: "opened 5 days ago",
        statsText: "+120 −30 · 7 files · 3 commits",
        sizeText: "+120 −30 · 7 files",
        status: .preview,
        tags: [
            TagModel("on hold · approve-release", tint: .orange, systemImage: "hand.raised"),
            TagModel("behind dev", tint: .orange, systemImage: "arrow.down"),
        ],
        facts: [TagModel("worktree", tint: .teal, systemImage: "folder", hint: "The source branch has a worktree")],
        pipelineTag: .icon("checkmark.circle.fill", tint: .green, hint: "Pipeline passed 1 hr. ago. Click to open it."),
        pipelineURL: nil,
        labelTags: [TagModel("feature", tint: .secondary, systemImage: "tag", hint: "Label on GitLab. Click to show only merge requests with this label")],
        usesPlainTags: false,
        webURL: URL(string: "https://gitlab.com/example/app/-/merge_requests/1842"),
        canCheckOut: true,
        canCreateWorktree: true,
        canSwitchBranch: true,
        worktreePath: nil,
        canFixThreads: true,
        openThreadCount: 2,
        threadsMenu: nil,
        isWatched: false,
        watchTitle: "Watch",
        watchIcon: "bell",
        subscriptionTitle: "Unsubscribe on GitLab",
        subscriptionIcon: "speaker.slash",
        subscribes: false,
        primaryActions: [.preview],
        prominentAction: PullRequestActionModel.preview.id,
        actions: [PullRequestActionModel(id: .markDraft, title: "Mark as Draft", systemImage: "pencil.circle", hint: "Add the Draft mark")],
        mergeTitle: "Merge !1842 into dev?",
        autoMergeTitle: "Merge !1842 into dev when the pipeline passes?",
        squashByDefault: true,
        removeSourceBranchByDefault: true,
        isBusy: false,
        isExpanded: false,
        configActions: [.preview]
    )
}
