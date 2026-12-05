import DevHubDomain
import DevHubUI
import Foundation
import Testing
import DevHubTestSupport
@testable import DevHubPresentation

@Suite struct PullRequestRowMapperTests {
    private let now = Date(timeIntervalSince1970: 1_000_000_000)

    @Test func openRequestWithStatusAndThreads() {
        let request = PullRequestSummaryFixture.request(iid: 7, source: "feature/login", state: .opened, hasConflicts: true, detail: .notApproved, comments: 3, threadCount: 2, resolvedThreadCount: 1)

        let model = map(request, username: "sam", scope: .all)

        #expect(model.id == 7)
        #expect(model.reference == "!7")
        #expect(model.title == "ABC-5: Login")
        #expect(model.icon == "arrow.triangle.pull")
        #expect(model.iconTint == Tint.blue)
        #expect(model.iconHint == "Open")
        #expect(model.author == "sam")
        #expect(model.authorTint == .blue)
        #expect(model.authorHint == "Opened by you")
        #expect(model.targetBranch == "dev")
        #expect(model.sourceBranch == "feature/login")
        #expect(model.dateText == nil)
        #expect(model.dateHint == nil)
        #expect(model.statsText == nil)
        #expect(model.sizeText == nil)
        #expect(model.isNew == false)
        #expect(model.avatarName == "sam")
        #expect(model.stateTag == nil)
        #expect(model.tags == [
            TagModel("conflicts", tint: .red, systemImage: "exclamationmark.triangle.fill", hint: "GitLab cannot merge it: rebase on dev and solve the conflicts"),
        ])
        #expect(model.facts.isEmpty)
        #expect(model.openThreadCount == 1)
        #expect(model.status.conversation == .loaded(PullRequestStatusConversation(commentCount: 3, openThreadCount: 1, openText: "1 open", hint: "3 comments, 1 of 2 threads open")))
        #expect(model.pipelineTag == nil)
        #expect(model.labelTags.isEmpty)
        #expect(model.webURL == request.webURL)
        #expect(model.canCheckOut)
        #expect(model.isExpanded == false)
        #expect(model.hasTags)
    }

    @Test func theStateColumnCarriesThreadsChecksAndReviewSoTheyAreNoTags() {
        let request = PullRequestSummaryFixture.request(iid: 7, source: "x", state: .opened, author: "me", detail: .discussionsNotResolved, comments: 9, threadCount: 3)
        let waiting = PullRequestSummaryFixture.request(iid: 8, source: "y", state: .opened, author: "me", detail: .ciStillRunning)
        let approval = PullRequestSummaryFixture.request(iid: 9, source: "z", state: .opened, author: "me", detail: .notApproved)

        #expect(map(request).tags.isEmpty)
        #expect(map(request).status.conversation.value?.openThreadCount == 3)
        #expect(map(waiting).tags.isEmpty)
        #expect(map(approval).tags.isEmpty)
    }

    @Test func theAuthorIsHiddenInMine() {
        let request = PullRequestSummaryFixture.request(iid: 7, source: "x", state: .opened, author: "me")

        #expect(map(request, scope: .mine).author == "")
        #expect(map(request, scope: .mine).authorHint == "Opened by you")
        #expect(map(request, scope: .all).author == "me")
    }

    @Test func pipelineApprovalsLabelsAndReview() {
        let pipelineURL = URL(string: "https://gitlab.example.com/team/app/-/pipelines/9")
        let request = PullRequestSummaryFixture.request(
            iid: 7,
            source: "x",
            state: .opened,
            pipeline: PipelineInfo(status: .failed, webURL: pipelineURL, updatedAt: nil, failedJobCount: 2),
            approvedBy: ["kim"],
            labels: ["feature", "tech"]
        )

        let model = map(request, isExpanded: true)

        #expect(model.pipelineTag == TagModel("pipeline failed", tint: .red, systemImage: "xmark.circle.fill", hint: "2 jobs failed. Click to open it."))
        #expect(model.pipelineURL == pipelineURL)
        #expect(model.authorTint == nil)
        #expect(model.authorHint == "Opened by sam")
        #expect(model.tags.isEmpty)
        #expect(model.status.review == .loaded(PullRequestStatusMark(systemImage: "checkmark.seal.fill", tint: .green, hint: "Approved by kim")))
        #expect(model.labelTags.map(\.text) == ["feature", "tech"])
        #expect(model.labelTags.allSatisfy { $0.systemImage == "tag" && $0.hint == "Label on GitLab. Click to show only merge requests with this label" })
        #expect(model.isExpanded)
    }

    @Test(arguments: [CheckStatus.success, .running, .pending, .failed])
    func everyPipelineIsShown(status: CheckStatus) {
        let url = URL(string: "https://gitlab.example.com/p/1")
        let request = PullRequestSummaryFixture.request(iid: 7, source: "x", state: .opened, pipeline: PipelineInfo(status: status, webURL: url, updatedAt: nil))

        let model = map(request)

        #expect(model.pipelineTag == PullRequestTagMapper.compactPipelineTag(request.pipeline!, words: .gitLab))
        #expect(model.pipelineURL == url)
    }

    @Test func actionsMergeDefaultsAndBusyState() {
        let request = PullRequestSummaryFixture.request(iid: 7, source: "x", state: .opened, detail: .mergeable, squashOnMerge: true, removesSourceBranch: false)

        let model = map(request, isBusy: true)

        #expect(model.primaryActions.map(\.id) == [.approve, .merge])
        #expect(model.prominentAction == .approve)
        #expect(model.actions.map(\.id) == [.markDraft, .rebase])
        #expect(model.mergeTitle == "Merge !7 into dev?")
        #expect(model.squashByDefault)
        #expect(model.removeSourceBranchByDefault == false)
        #expect(model.isBusy)
        #expect(map(PullRequestSummaryFixture.request(iid: 7, source: "x", state: .merged)).actions.isEmpty)
    }

    @Test func anUnsetBranchRemovalDefaultsToOn() {
        let request = PullRequestSummaryFixture.request(iid: 7, source: "x", state: .opened)

        #expect(map(request).removeSourceBranchByDefault)
        #expect(map(request).squashByDefault == false)
    }

    @Test func readyToMergeIsAGreenTag() {
        let request = PullRequestSummaryFixture.request(iid: 7, source: "x", state: .opened, author: "me", detail: .mergeable)

        #expect(map(request).tags == [TagModel("ready to merge", tint: .green, hint: "GitLab merge status: mergeable")])
    }

    @Test func theReviewQueueHidesTheReviewTag() {
        let request = PullRequestSummaryFixture.request(iid: 7, source: "x", state: .opened)

        #expect(map(request, scope: .reviewing).tags.isEmpty)
    }

    @Test func myApprovalIsShownAsYou() {
        let request = PullRequestSummaryFixture.request(iid: 7, source: "x", state: .opened, approvedBy: ["me", "kim"])

        #expect(map(request).status.review == .loaded(PullRequestStatusMark(systemImage: "checkmark.seal.fill", tint: .green, hint: "Approved by you, kim")))
    }

    @Test func sizeCommitsAndAge() {
        let request = PullRequestSummaryFixture.request(
            iid: 7,
            source: "x",
            state: .opened,
            author: "me",
            updatedAt: now.addingTimeInterval(-3_600),
            createdAt: now.addingTimeInterval(-12 * 86_400),
            commitCount: 3,
            diffStats: DiffStats(additions: 120, deletions: 30, fileCount: 7)
        )

        let model = map(request)

        #expect(model.statsText == "+120 −30 · 7 files · 3 commits")
        #expect(model.sizeText == "+120 −30 · 7 files")
        #expect(model.status.ageText == "1h")
        #expect(model.status.ageHint?.contains("opened ") == true)
        #expect(model.dateText?.hasPrefix("updated ") == true)
        #expect(model.dateHint?.hasPrefix("opened ") == true)
    }

    @Test func oneFileAndOneCommitAreSingular() {
        let request = PullRequestSummaryFixture.request(iid: 7, source: "x", state: .opened, commitCount: 1, diffStats: DiffStats(additions: 1, deletions: 0, fileCount: 1))

        #expect(map(request).statsText == "+1 −0 · 1 file · 1 commit")
    }

    @Test func behindAndStaleRequests() {
        let request = PullRequestSummaryFixture.request(iid: 7, source: "x", state: .opened, author: "me", updatedAt: now.addingTimeInterval(-15 * 86_400), isBehindTarget: true)

        #expect(map(request).tags.map(\.text) == ["behind dev", "stale"])
        #expect(map(request).tags.map(\.tint) == [.orange, .orange])
    }

    @Test func aMergedRequestNamesWhoMergedIt() {
        let request = PullRequestSummaryFixture.request(iid: 7, source: "x", state: .merged, updatedAt: now, mergedAt: now.addingTimeInterval(-86_400), mergedBy: "kim", isBehindTarget: true)
        let closed = PullRequestSummaryFixture.request(iid: 7, source: "x", state: .closed, updatedAt: now, closedAt: now.addingTimeInterval(-86_400))

        #expect(map(request).dateText?.hasPrefix("merged by kim ") == true)
        #expect(map(request).tags.isEmpty)
        #expect(map(request).stateTag?.text == "merged")
        #expect(map(request).stateTag?.tint == .purple)
        #expect(map(request).status.ageText == "1d")
        #expect(map(closed).dateText?.hasPrefix("closed ") == true)
    }

    @Test func aRequestUpdatedAfterTheLastVisitIsNew() {
        let request = PullRequestSummaryFixture.request(iid: 7, source: "x", state: .opened, updatedAt: now)

        #expect(map(request, seenAt: now.addingTimeInterval(-60)).isNew)
        #expect(map(request, seenAt: now.addingTimeInterval(60)).isNew == false)
        #expect(map(request, seenAt: nil).isNew == false)
    }

    @Test func draftRequest() {
        let request = PullRequestSummaryFixture.request(iid: 1, source: "x", state: .opened, isDraft: true, detail: .draftStatus)

        let model = map(request)

        #expect(model.iconTint == Tint.gray)
        #expect(model.iconHint == "Draft")
        #expect(model.tags.isEmpty)
        #expect(model.stateTag == TagModel("draft", tint: .gray, systemImage: "pencil.circle", hint: "Draft: not ready for review"))
    }

    @Test(arguments: ["unchecked", "checking"])
    func pendingMergeCheckHasNoTag(status: String) {
        let request = PullRequestSummaryFixture.request(iid: 1, source: "x", state: .opened, author: "me", detail: .other(status))

        #expect(map(request).tags.isEmpty)
    }

    @Test(arguments: [
        (PullRequestState.merged, "arrow.triangle.merge", Tint.purple, "Merged"),
        (.closed, "xmark.circle", .secondary, "Closed"),
    ])
    func finishedRequest(state: PullRequestState, icon: String, tint: Tint, hint: String) {
        let request = PullRequestSummaryFixture.request(iid: 1, source: "x", state: state, hasConflicts: true, detail: .needRebase, threadCount: 2)

        let model = map(request)

        #expect(model.icon == icon)
        #expect(model.iconTint == tint)
        #expect(model.iconHint == hint)
        #expect(model.tags.isEmpty)
        #expect(model.stateTag?.text == state.name)
        #expect(model.stateTag?.tint == tint)
        #expect(model.canCheckOut == false)
    }

    @Test func autoMergeHasABlueTag() {
        let request = PullRequestSummaryFixture.request(iid: 7, source: "x", state: .opened, author: "me", isAutoMergeEnabled: true)

        let model = map(request)

        #expect(model.tags.map(\.text) == ["auto-merge"])
        #expect(model.tags.map(\.tint) == [.blue])
        #expect(model.autoMergeTitle == "Merge !7 into dev when the pipeline passes?")
    }

    @Test func fixThreadsNeedsAnOpenRequestWithOpenThreads() {
        let open = PullRequestSummaryFixture.request(iid: 7, source: "x", state: .opened, threadCount: 3, resolvedThreadCount: 1)
        let resolved = PullRequestSummaryFixture.request(iid: 7, source: "x", state: .opened, threadCount: 2, resolvedThreadCount: 2)
        let merged = PullRequestSummaryFixture.request(iid: 7, source: "x", state: .merged, threadCount: 3)

        #expect(map(open, local: .none).canFixThreads)
        #expect(map(resolved, local: .none).canFixThreads == false)
        #expect(map(merged, local: .none).canFixThreads == false)
    }

    @Test func localStateAddsATealTagAndChoosesTheActions() {
        let request = PullRequestSummaryFixture.request(iid: 7, source: "x", state: .opened, author: "me")

        let current = map(request, local: .active(path: "/repo", isMain: true))
        let worktree = map(request, local: .worktree(path: "/wt/x"))
        let local = map(request, local: .local)
        let dirty = map(request, local: .local, isMainCheckoutClean: false)
        let none = map(request, local: .none)

        #expect(current.facts.map(\.text) == ["active"])
        #expect(current.canCreateWorktree == false)
        #expect(current.canSwitchBranch == false)
        #expect(worktree.facts.map(\.text) == ["worktree"])
        #expect(worktree.worktreePath == "/wt/x")
        #expect(worktree.canCreateWorktree == false)
        #expect(local.facts.map(\.text) == ["local"])
        #expect(local.facts.map(\.tint) == [.teal])
        #expect(local.canSwitchBranch)
        #expect(local.canCreateWorktree)
        #expect(dirty.canSwitchBranch == false)
        #expect(none.facts.isEmpty)
        #expect(none.canCreateWorktree)
        #expect(none.worktreePath == nil)
    }

    @Test func aFinishedRequestShowsNoLocalState() {
        let request = PullRequestSummaryFixture.request(iid: 7, source: "x", state: .merged)

        let model = map(request, local: .local)

        #expect(model.tags.isEmpty)
        #expect(model.facts.isEmpty)
        #expect(model.canSwitchBranch == false)
        #expect(model.canCreateWorktree == false)
    }

    @Test func theTicketComesFromTheTitleAndTheLinkTextIsReady() {
        let request = PullRequestSummaryFixture.request(iid: 7, source: "feature/ABC-9-x", state: .opened, title: "Fix the crash")

        let model = map(request)

        #expect(model.ticket == TicketModel(key: "ABC-9", url: URL(string: "https://jira.example.com/browse/ABC-9"), hint: "Open ABC-9 in the tracker"))
        #expect(model.linkText == "!7 Fix the crash\nhttps://gitlab.example.com/team/app/-/merge_requests/7")
        #expect(map(PullRequestSummaryFixture.request(iid: 7, source: "x", state: .opened)).ticket?.key == "ABC-5")
    }

    @Test func configActionsReachOpenRowsOnly() {
        let open = PullRequestSummaryFixture.request(iid: 7, source: "x", state: .opened)
        let merged = PullRequestSummaryFixture.request(iid: 8, source: "y", state: .merged)

        #expect(map(open, configActions: [.preview]).configActions == [.preview])
        #expect(map(merged, configActions: [.preview]).configActions.isEmpty)
    }

    @Test func aWatchedRequestGetsATagAndTheStopItem() {
        let request = PullRequestSummaryFixture.request(iid: 7, source: "feature/login", state: .opened)

        let watched = map(request, watched: [7])
        let plain = map(request)

        #expect(watched.isWatched)
        #expect(watched.watchTitle == "Stop Watching")
        #expect(watched.watchIcon == "bell.slash")
        #expect(watched.facts.contains(TagModel("watching", tint: .teal, systemImage: "bell", hint: "DevHub reports approvals, requests for changes, failed pipeline, new comments and the merge of this merge request")))
        #expect(plain.isWatched == false)
        #expect(plain.watchTitle == "Watch")
        #expect(plain.watchIcon == "bell")
        #expect(plain.facts.contains { $0.text == "watching" } == false)
    }

    @Test func aJobOnHoldIsTaggedOnAnOpenRequest() {
        let open = map(PullRequestSummaryFixture.request(iid: 7, source: "x", state: .opened), onHold: [7: ["approve-release"]])
        let other = map(PullRequestSummaryFixture.request(iid: 8, source: "y", state: .opened), onHold: [7: ["approve-release"]])
        let merged = map(PullRequestSummaryFixture.request(iid: 7, source: "x", state: .merged), onHold: [7: ["approve-release"]])

        #expect(open.tags.contains(PullRequestTagMapper.onHoldTag(jobs: ["approve-release"], words: .gitLab)))
        #expect(other.tags.contains { $0.text.hasPrefix("on hold") } == false)
        #expect(merged.tags.contains { $0.text.hasPrefix("on hold") } == false)
    }

    @Test func anOpenRequestOfSomeoneElseOffersTheOtherSubscriptionState() {
        let subscribed = map(PullRequestSummaryFixture.request(iid: 7, source: "x", state: .opened, isSubscribed: true))
        let unsubscribed = map(PullRequestSummaryFixture.request(iid: 8, source: "y", state: .opened, isSubscribed: false))

        #expect(subscribed.subscriptionTitle == "Unsubscribe on GitLab")
        #expect(subscribed.subscriptionIcon == "speaker.slash")
        #expect(subscribed.subscribes == false)
        #expect(unsubscribed.subscriptionTitle == "Subscribe on GitLab")
        #expect(unsubscribed.subscriptionIcon == "speaker.wave.2")
        #expect(unsubscribed.subscribes)
    }

    @Test func aChangeMadeInDevHubDecidesTheSubscriptionItem() {
        let model = map(PullRequestSummaryFixture.request(iid: 7, source: "x", state: .opened, isSubscribed: true), subscriptionChanges: [7: false])

        #expect(model.subscriptionTitle == "Subscribe on GitLab")
        #expect(model.subscribes)
    }

    @Test func noSubscriptionItemForMyRequestAClosedOneOrAnUnknownState() {
        #expect(map(PullRequestSummaryFixture.request(iid: 7, source: "x", state: .opened, author: "me", isSubscribed: true)).subscriptionTitle == nil)
        #expect(map(PullRequestSummaryFixture.request(iid: 8, source: "y", state: .merged, isSubscribed: true)).subscriptionTitle == nil)
        #expect(map(PullRequestSummaryFixture.request(iid: 9, source: "z", state: .opened)).subscriptionTitle == nil)
        #expect(map(PullRequestSummaryFixture.request(iid: 10, source: "w", state: .opened, isSubscribed: true), username: nil).subscriptionTitle == nil)
    }

    @Test func aClosedRequestCannotBeWatched() {
        let model = map(PullRequestSummaryFixture.request(iid: 7, source: "x", state: .merged), watched: [7])

        #expect(model.watchTitle == nil)
        #expect(model.facts.contains { $0.text == "watching" } == false)
    }

    @Test func theAssignedRuleTagsOnlyRequestsForMyTeam() {
        let forTeam = PullRequestSummaryFixture.request(iid: 7, source: "x", state: .opened, requestedTeams: ["example/ios"])
        let forOthers = PullRequestSummaryFixture.request(iid: 8, source: "y", state: .opened, reviewers: ["kim"])
        var context = PullRequestRowContext(username: "me", scope: .all, seenAt: nil, now: now, isMainCheckoutClean: true, ticket: .standard, words: .gitLab, staleDays: 14, hiddenFiles: [], watchedIDs: [])
        context.reviewTeams = ["example/ios"]
        context.reviewQueue = .assigned

        let tagged = PullRequestRowMapper.model(for: forTeam, context: context, local: .none, isBusy: false, isExpanded: false, configActions: [])
        let untagged = PullRequestRowMapper.model(for: forOthers, context: context, local: .none, isBusy: false, isExpanded: false, configActions: [])

        #expect(tagged.status.review == .loaded(PullRequestStatusMark(systemImage: "eye.fill", tint: .indigo, hint: "Needs your review. Opened by sam, asks for a review from you or your team, you have not approved it")))
        #expect(untagged.status.review.value?.tint != .indigo)
        #expect(untagged.primaryActions.contains { $0.id == .approve } == false)
    }

    @Test func atMostTwoAttentionTagsShowAndTheRestBecomeGreyFacts() {
        let request = PullRequestSummaryFixture.request(
            iid: 7,
            source: "x",
            state: .opened,
            author: "me",
            hasConflicts: true,
            updatedAt: now.addingTimeInterval(-15 * 86_400),
            isBehindTarget: true,
            isAutoMergeEnabled: true
        )

        let model = map(request, onHold: [7: ["approve-release"]])

        #expect(model.tags.map(\.text) == ["conflicts", "on hold · approve-release"])
        #expect(model.facts.map(\.text) == ["behind dev", "auto-merge", "stale"])
        #expect(model.facts.map(\.tint) == [.secondary, .secondary, .secondary])
    }

    @Test(arguments: [
        (MergeReadiness.needRebase, true, [String]()),
        (.needRebase, false, ["needs rebase"]),
        (.other("conflict"), false, ["conflict"]),
        (.mergeable, false, ["ready to merge"]),
    ])
    func mergeStatusTagsSkipWhatAnotherTagSays(detail: MergeReadiness, isBehind: Bool, texts: [String]) {
        let request = PullRequestSummaryFixture.request(iid: 7, source: "x", state: .opened, author: "me", detail: detail, isBehindTarget: isBehind)

        let tags = map(request).tags.map(\.text).filter { $0.hasPrefix("behind") == false }

        #expect(tags == texts)
    }

    @Test func mergeIsTheMainActionWhenThereIsNoApprove() {
        let request = PullRequestSummaryFixture.request(iid: 7, source: "x", state: .opened, author: "me", detail: .mergeable)
        let merged = PullRequestSummaryFixture.request(iid: 8, source: "y", state: .merged)

        #expect(map(request).primaryActions.map(\.id).contains(.approve) == false)
        #expect(map(request).prominentAction == .merge)
        #expect(map(merged).prominentAction == nil)
    }

    @Test func theThreadsMenuNamesTheCountAndStartsWithTheDefaultTool() throws {
        let request = PullRequestSummaryFixture.request(iid: 7, source: "x", state: .opened, threadCount: 3, resolvedThreadCount: 1)

        let menu = try #require(map(request, threadsTool: .copilot).threadsMenu)

        #expect(menu.entries == [
            .launch(.copilot, title: "Fix 2 Threads with Copilot CLI"),
            .launch(.claude, title: "Fix 2 Threads with Claude Code"),
            .checkFirst,
        ])
        #expect(menu.request == nil)
        #expect(menu.summary == request)
        #expect(map(request).openThreadCount == 2)
        #expect(map(request).canFixThreads)
    }

    @Test func loadedThreadsGiveTheLaunchRequestAndTheirCount() throws {
        let request = PullRequestSummaryFixture.request(iid: 7, source: "x", state: .opened, threadCount: 5, resolvedThreadCount: 1)
        let thread = ReviewThread(id: "t1", noteID: 1, author: "alex", body: "Rename this", filePath: "App.swift", line: 3, isOnOldLine: false, replies: [])

        let menu = try #require(map(request, details: [7: PullRequestDetails(description: "", threads: [thread])]).threadsMenu)

        #expect(menu.entries.first == .launch(.claude, title: "Fix 1 Thread with Claude Code"))
        #expect(menu.request?.touchpoint == .reviewThreads)
        #expect(menu.request?.count == 1)
        #expect(menu.request?.checkout == .branch("x"))
    }

    @Test func noThreadsMenuWithoutOpenThreadsOnAClosedRequestOrWhenTheTouchpointIsOff() {
        let resolved = PullRequestSummaryFixture.request(iid: 7, source: "x", state: .opened, threadCount: 2, resolvedThreadCount: 2)
        let merged = PullRequestSummaryFixture.request(iid: 8, source: "y", state: .merged, threadCount: 2)
        let open = PullRequestSummaryFixture.request(iid: 9, source: "z", state: .opened, threadCount: 2)

        #expect(map(resolved).threadsMenu == nil)
        #expect(map(merged).threadsMenu == nil)
        #expect(map(open, threadsTool: nil).threadsMenu == nil)
        #expect(map(open, threadsTool: nil).canFixThreads)
    }

    @Test func thePreviewHasTheSampleStateColumn() {
        #expect(PullRequestRowModel.preview.status == .preview)
        #expect(PullRequestRowModel.preview.tags.count <= PullRequestRowMapper.maxAttentionTags)
    }

    private func map(
        _ request: PullRequestSummary,
        username: String? = "me",
        scope: PullRequestScope = .all,
        seenAt: Date? = nil,
        local: PullRequestLocalState = .none,
        isMainCheckoutClean: Bool = true,
        isBusy: Bool = false,
        isExpanded: Bool = false,
        configActions: [ConfigActionItemModel] = [],
        watched: Set<Int> = [],
        subscriptionChanges: [Int: Bool] = [:],
        onHold: [Int: [String]] = [:],
        details: [Int: PullRequestDetails] = [:],
        threadsTool: AIProvider? = .claude
    ) -> PullRequestRowModel {
        var context = PullRequestRowContext(username: username, scope: scope, seenAt: seenAt, now: now, isMainCheckoutClean: isMainCheckoutClean, ticket: .linking("https://jira.example.com/browse/{key}"), words: .gitLab, staleDays: 14, hiddenFiles: [], watchedIDs: watched, subscriptionChanges: subscriptionChanges, onHoldJobs: onHold)
        context.details = details
        context.reviewThreadsTool = threadsTool
        return PullRequestRowMapper.model(
            for: request,
            context: context,
            local: local,
            isBusy: isBusy,
            isExpanded: isExpanded,
            configActions: configActions
        )
    }
}
