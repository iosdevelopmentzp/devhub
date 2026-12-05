import Foundation
import DevHubDomain
import DevHubUI

enum PullRequestRowMapper {

    static func model(for request: PullRequestSummary, context: PullRequestRowContext, local: PullRequestLocalState, isBusy: Bool, isExpanded: Bool, configActions: [ConfigActionItemModel]) -> PullRequestRowModel {
        let username = context.username
        let words = context.words
        let isOpen = request.state == .opened
        let isWatched = context.watchedIDs.contains(request.iid)
        let isSubscribed = PullRequestSubscriptionPolicy.isSubscribed(request, changes: context.subscriptionChanges)
        let canSubscribe = isSubscribed != nil && PullRequestSubscriptionPolicy.canChange(request, username: username)
        let primary = PullRequestActionMapper.primary(for: request, reviewer: context.reviewer, words: words)
        let attention = attentionTags(request, context: context)
        return PullRequestRowModel(
            id: request.id,
            reference: words.reference(request.iid),
            title: request.title,
            icon: icon(request),
            iconTint: tint(request),
            iconHint: stateTitle(request),
            isNew: PullRequestAgePolicy.isNew(request, seenAt: context.seenAt),
            avatarName: request.author,
            stateTag: stateTag(request),
            ticket: TicketMapper.model(for: [request.title, request.sourceBranch], ticket: context.ticket),
            linkText: RequestLinkText.pullRequest(request, words: words),
            author: context.scope == .mine ? "" : request.author,
            authorTint: request.author == username ? .blue : nil,
            authorHint: request.author == username ? "Opened by you" : "Opened by \(request.author)",
            sourceBranch: request.sourceBranch,
            targetBranch: request.targetBranch,
            dateText: dateText(request),
            dateHint: request.createdAt.map { "opened \($0.relativeDescription)" },
            statsText: statsText(request),
            sizeText: sizeText(request),
            status: PullRequestStatusMapper.column(for: request, context: context),
            tags: Array(attention.prefix(maxAttentionTags)),
            facts: facts(request, local: local, context: context) + attention.dropFirst(maxAttentionTags).map(PullRequestCalmStyleMapper.quiet),
            pipelineTag: request.pipeline.map { PullRequestTagMapper.compactPipelineTag($0, words: words) },
            pipelineURL: request.pipeline?.webURL,
            labelTags: request.labels.map { TagModel($0, tint: .secondary, systemImage: "tag", hint: "Label on \(words.name). Click to show only \(words.requests) with this label") },
            usesPlainTags: false,
            webURL: request.webURL,
            canCheckOut: isOpen,
            canCreateWorktree: isOpen && (local == .local || local == .none),
            canSwitchBranch: isOpen && local == .local && context.isMainCheckoutClean,
            worktreePath: PullRequestLocalStateMapper.checkoutPath(of: local),
            canFixThreads: isOpen && request.openThreadCount > 0,
            openThreadCount: isOpen ? request.openThreadCount : 0,
            threadsMenu: PullRequestRowThreadsMenuMapper.menu(for: request, threads: context.details[request.iid]?.threads, tool: context.reviewThreadsTool, words: words),
            isWatched: isWatched,
            watchTitle: isOpen ? (isWatched ? "Stop Watching" : "Watch") : nil,
            watchIcon: isWatched ? "bell.slash" : "bell",
            subscriptionTitle: canSubscribe ? (isSubscribed == true ? "Unsubscribe on \(words.hostTitle)" : "Subscribe on \(words.hostTitle)") : nil,
            subscriptionIcon: isSubscribed == true ? "speaker.slash" : "speaker.wave.2",
            subscribes: isSubscribed != true,
            primaryActions: primary,
            prominentAction: prominentAction(in: primary),
            actions: PullRequestActionMapper.overflow(for: request, reviewer: context.reviewer, words: words),
            mergeTitle: "Merge \(words.reference(request.iid)) into \(request.targetBranch)?",
            autoMergeTitle: "Merge \(words.reference(request.iid)) into \(request.targetBranch) when \(words.checksPass)?",
            squashByDefault: request.squashOnMerge,
            removeSourceBranchByDefault: request.removesSourceBranch ?? true,
            isBusy: isBusy,
            isExpanded: isExpanded,
            configActions: request.state == .opened ? configActions : []
        )
    }

    static let maxAttentionTags = 2

    static func prominentAction(in actions: [PullRequestActionModel]) -> PullRequestActionModel.Kind? {
        let kinds = actions.map(\.id)
        if kinds.contains(.approve) { return .approve }
        return kinds.contains(.merge) ? .merge : nil
    }

    static func reviewHint(_ request: PullRequestSummary, rule: ReviewQueueRule) -> String {
        switch rule {
        case .open: "Opened by \(request.author), not a draft, you have not approved it"
        case .assigned: "Opened by \(request.author), asks for a review from you or your team, you have not approved it"
        }
    }

    static func attentionTags(_ request: PullRequestSummary, context: PullRequestRowContext) -> [TagModel] {
        guard request.state == .opened else { return [] }
        let words = context.words
        var tags: [TagModel] = []
        if request.hasConflicts {
            tags.append(PullRequestTagMapper.conflictsTag(targetBranch: request.targetBranch, words: words))
        }
        if let jobs = context.onHoldJobs[request.iid], jobs.isEmpty == false {
            tags.append(PullRequestTagMapper.onHoldTag(jobs: jobs, words: words))
        }
        if request.isBehindTarget {
            tags.append(PullRequestTagMapper.behindTag(targetBranch: request.targetBranch, words: words))
        }
        if let detail = request.detailedStatus, showsDetail(detail, of: request), let tag = PullRequestTagMapper.detailTag(detail, words: words) {
            tags.append(tag)
        }
        if request.isAutoMergeEnabled {
            tags.append(TagModel("auto-merge", tint: .blue, systemImage: "clock.badge.checkmark", hint: "\(words.hostTitle) merges it into \(request.targetBranch) when \(words.checksPass)"))
        }
        if PullRequestAgePolicy.isStale(request, now: context.now, staleDays: context.staleDays) {
            tags.append(staleTag(context))
        }
        return tags
    }

    private static func facts(_ request: PullRequestSummary, local: PullRequestLocalState, context: PullRequestRowContext) -> [TagModel] {
        guard request.state == .opened else { return [] }
        var facts = [PullRequestLocalStateMapper.tag(for: local)].compactMap { $0 }
        if context.watchedIDs.contains(request.iid) {
            facts.append(TagModel("watching", tint: .teal, systemImage: "bell", hint: "DevHub reports approvals, requests for changes, failed \(context.words.checks), new comments and the merge of this \(context.words.request)"))
        }
        return facts
    }

    private static func staleTag(_ context: PullRequestRowContext) -> TagModel {
        TagModel("stale", tint: .orange, systemImage: "hourglass", hint: "No update for \(context.staleDays) days or more")
    }

    private static func stateTag(_ request: PullRequestSummary) -> TagModel? {
        switch request.state {
        case .merged: TagModel("merged", tint: .purple, systemImage: "arrow.triangle.merge", hint: "Merged")
        case .closed: TagModel("closed", tint: .secondary, systemImage: "xmark.circle", hint: "Closed without a merge")
        case .opened: request.isDraft ? TagModel("draft", tint: .gray, systemImage: "pencil.circle", hint: "Draft: not ready for review") : nil
        default: TagModel(request.state.name, tint: .secondary)
        }
    }

    private static func showsDetail(_ detail: MergeReadiness, of request: PullRequestSummary) -> Bool {
        switch detail {
        case .notApproved, .ciMustPass, .ciStillRunning, .discussionsNotResolved: false
        case .needRebase: request.isBehindTarget == false
        case .other("conflict"): request.hasConflicts == false
        default: true
        }
    }

    static func dateText(_ request: PullRequestSummary) -> String? {
        switch request.state {
        case .merged:
            if let mergedAt = request.mergedAt {
                return "merged\(request.mergedBy.map { " by \($0)" } ?? "") \(mergedAt.relativeDescription)"
            }
        case .closed:
            if let closedAt = request.closedAt {
                return "closed \(closedAt.relativeDescription)"
            }
        default:
            break
        }
        return request.updatedAt.map { "updated \($0.relativeDescription)" }
    }

    private static func statsText(_ request: PullRequestSummary) -> String? {
        let parts = [sizeText(request), request.commitCount.map { CountText.count($0, "commit") }].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private static func sizeText(_ request: PullRequestSummary) -> String? {
        request.diffStats.map { "+\($0.additions) −\($0.deletions) · \(CountText.count($0.fileCount, "file"))" }
    }

    private static func icon(_ request: PullRequestSummary) -> String {
        switch request.state {
        case .merged: "arrow.triangle.merge"
        case .closed: "xmark.circle"
        default: "arrow.triangle.pull"
        }
    }

    private static func tint(_ request: PullRequestSummary) -> Tint {
        switch request.state {
        case .merged: .purple
        case .closed: .secondary
        default: request.isDraft ? .gray : .blue
        }
    }

    private static func stateTitle(_ request: PullRequestSummary) -> String {
        if request.isDraft, request.state == .opened { return "Draft" }
        switch request.state {
        case .opened: return "Open"
        case .merged: return "Merged"
        case .closed: return "Closed"
        default: return request.state.name.capitalized
        }
    }
}
