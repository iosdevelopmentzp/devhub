import Foundation
import DevHubDomain
import DevHubUI

enum PullRequestDetailsMapper {

    static func model(
        summary: PullRequestSummary,
        details: PullRequestDetails?,
        diffs: [PullRequestFileDiff]?,
        error: String?,
        review: PullRequestReviewState,
        context: PullRequestRowContext
    ) -> PullRequestDetailsModel {
        if let error {
            return PullRequestDetailsModel(content: .failure(error))
        }
        guard let details, let diffs else { return PullRequestDetailsModel(content: .loading) }
        let words = context.words
        let paths = diffs.map(\.path)
        let groupMatches = FileGroupPolicy.matches(in: paths, groups: context.fileGroups)
        let hidden = HiddenFilePolicy.hiddenPaths(in: paths, patterns: context.hiddenFiles, chosen: review.chosenHiddenFiles)
            .union(FileGroupPolicy.hiddenPaths(in: groupMatches, toggled: review.toggledGroups))
        let grouped = FileGroupPolicy.groupedPaths(in: groupMatches)
        let visible = review.showsHiddenFiles ? diffs : diffs.filter { hidden.contains($0.path) == false }
        let additions = visible.reduce(0) { $0 + $1.additions }
        let deletions = visible.reduce(0) { $0 + $1.deletions }
        let viewedCount = visible.filter { review.viewedFiles.contains($0.id) }.count
        let expandedCount = visible.filter { review.expandedFiles.contains($0.id) }.count
        let changed = Set(review.changedSinceReview)
        let shown = review.showsOnlyChangedSinceReview && changed.isEmpty == false ? visible.filter { changed.contains($0.path) } : visible
        let threadContext = ReviewThreadContext(summary: summary, username: context.username, words: words)
        let threadRows = details.threads.map { ReviewThreadRowMapper.model(for: $0, diffs: visible, context: threadContext, isBusy: review.busyThreads.contains($0.id), isResolved: false, memo: review.memo) }
        let openIDs = Set(details.threads.map(\.id))
        let resolvedRows = review.resolvedThreads
            .filter { openIDs.contains($0.id) == false }
            .map { ReviewThreadRowMapper.model(for: $0, diffs: visible, context: threadContext, isBusy: false, isResolved: true, memo: review.memo) }
        let groups = PipelineJobLaunchMapper.attaching(to: PipelineJobRowMapper.groups(for: details.jobs, review: review, words: words, now: context.now), summary: summary, words: words)
        let failedLinks = details.jobs.isEmpty ? details.failedJobs.map { PullRequestDetailsModel.JobLink(title: jobTitle($0), url: $0.webURL) } : []
        let duration = (details.pipelineDuration ?? summary.pipeline?.duration).map { DurationFormat.text(TimeInterval($0)) }
        let pipelineTag = summary.pipeline.map { PullRequestTagMapper.pipelineTag($0, subject: "\(words.checksTitle) of the last commit", words: words) }
        let ciNotice = ciNotice(review: review)
        let reviewNotice = reviewNotice(review: review, words: words)
        let hasChecks = pipelineTag != nil || groups.isEmpty == false || failedLinks.isEmpty == false || ciNotice != nil || review.ciHistory.isEmpty == false
        let threadsLaunch = summary.state == .opened && details.threads.isEmpty == false
            ? AILaunchRequestMapper.reviewThreads(summary, threads: details.threads, reference: words.reference(summary.iid), noun: words.request)
            : nil
        let attention = PullRequestDetailsAttentionMapper.attention(
            for: PullRequestDetailsAttentionMapper.Input(
                summary: summary,
                username: context.username,
                threadCount: details.threads.count,
                failedJobCount: PullRequestDetailsChecksMapper.failedJobCount(in: groups, links: failedLinks),
                ciNotice: ciNotice,
                reviewNotice: reviewNotice,
                checksLaunch: PipelineJobLaunchMapper.checksRequest(groups: groups, links: failedLinks, summary: summary, words: words),
                threadsLaunch: threadsLaunch
            ),
            words: words
        )
        return PullRequestDetailsModel(
            content: .loaded(
                PullRequestDetailsModel.Loaded(
                    anchors: PullRequestDetailsAnchorMapper.chips(threadCount: details.threads.count, hasChecks: hasChecks, fileCount: visible.count, words: words),
                    attention: attention,
                    hasChecks: hasChecks,
                    checksFoldedText: PullRequestDetailsChecksMapper.foldedText(for: groups, durationText: duration),
                    stages: PipelineStageMapper.steps(for: groups),
                    pipelineTag: pipelineTag,
                    pipelineURL: summary.pipeline?.webURL,
                    pipelineDurationText: duration.map { "took \($0)" },
                    canCancelPipeline: summary.pipeline.map { $0.id != nil && PipelineStatePolicy.isActive($0.status) } ?? false,
                    ciNotice: ciNotice,
                    failedJobs: failedLinks,
                    jobsTitle: PipelineJobRowMapper.title(for: details.jobs, words: words),
                    jobGroups: PipelineStageMapper.failedFirst(groups),
                    autoRerun: autoRerun(review: review),
                    ciDiagnosticsHint: review.hasCIProvider ? ciDiagnosticsHint : nil,
                    ciHistoryTitle: review.ciHistory.isEmpty ? nil : "Previous CircleCI runs \(review.ciHistory.count)",
                    showsCIHistory: review.showsCIHistory,
                    ciHistory: review.ciHistory.map { CIHistoryRowMapper.model(for: $0, flaky: review.ciFlakyTests, isOpen: review.openCIHistoryRuns.contains($0.id), openTestMessages: review.openTestMessages, words: words) },
                    reviewLines: PullRequestReviewMapper.lines(for: summary, username: context.username, words: words),
                    description: description(details.description, memo: review.memo),
                    threadsTitle: details.threads.isEmpty ? "No open threads" : "Open threads \(details.threads.count)",
                    threadCount: details.threads.count,
                    threadsLaunch: threadsLaunch,
                    threads: threadRows + resolvedRows,
                    commentBox: commentBox(summary: summary, review: review, username: context.username, words: words),
                    filesTitle: "Files \(visible.count) · +\(additions) −\(deletions)" + (viewedCount > 0 ? " · \(viewedCount) viewed" : ""),
                    fileCount: visible.count,
                    filesStatsText: "+\(additions) −\(deletions)" + (viewedCount > 0 ? " · \(viewedCount) viewed" : ""),
                    hiddenFilesTitle: hiddenFilesTitle(count: hidden.count, shown: review.showsHiddenFiles),
                    hiddenFilesHint: hidden.isEmpty ? nil : hiddenFilesHint(count: hidden.count, shown: review.showsHiddenFiles),
                    hideSuggestion: hideSuggestion(HiddenFilePolicy.suggestedPaths(in: paths, hidden: hidden.union(grouped))),
                    fileGroups: PullRequestFileGroupChipMapper.models(for: groupMatches, groups: context.fileGroups, toggled: review.toggledGroups),
                    reviewNotice: reviewNotice,
                    people: PullRequestPeopleMapper.model(summary: summary, context: context),
                    explain: PullRequestExplainMapper.model(summary: summary, review: review, context: context),
                    showsHiddenFiles: review.showsHiddenFiles,
                    diffLayout: context.diffLayout,
                    isRefreshing: review.isRefreshing,
                    canExpandAllFiles: visible.count - viewedCount > expandedCount,
                    canCollapseAllFiles: expandedCount > 0,
                    hasThreadsInDiff: threadRows.contains { $0.canShowInDiff },
                    showsThreadsInDiff: review.showsThreadsInDiff,
                    find: find(in: shown, review: review),
                    files: shown.map { file in
                        var row = PullRequestFileRowMapper.hiding(
                            PullRequestFileRowMapper.model(for: file, review: review, threads: threadRows, layout: context.diffLayout, words: words, syntaxColors: context.syntaxColors),
                            isHidden: hidden.contains(file.path),
                            isChosen: review.chosenHiddenFiles.contains(file.path),
                            group: FileGroupPolicy.groupName(of: file.path, in: groupMatches)
                        )
                        row.reviewTag = changed.contains(file.path) ? changedSinceReviewTag : nil
                        return row
                    }
                )
            )
        )
    }

    static func find(in files: [PullRequestFileDiff], review: PullRequestReviewState) -> DiffFindModel {
        let query = review.find.query
        let matches = files.flatMap { file -> [DiffFindMatch] in
            guard file.isTooLarge == false else { return [] }
            let shown = PullRequestFileRowMapper.shown(file, review: review)
            return review.memo?.findMatches(in: shown, query: query) ?? DiffFindPolicy.matches(in: shown.diff, path: file.path, query: query)
        }
        let currentIndex = review.find.current.flatMap { matches.firstIndex(of: $0) }
        return DiffFindModel(
            query: query,
            matches: matches,
            currentIndex: currentIndex,
            countText: findCountText(query: query, count: matches.count, currentIndex: currentIndex),
            canStep: matches.isEmpty == false
        )
    }

    private static func findCountText(query: String, count: Int, currentIndex: Int?) -> String? {
        guard query.isEmpty == false else { return nil }
        guard count > 0 else { return "No matches" }
        guard let currentIndex else { return CountText.count(count, "match", "matches") }
        return "\(currentIndex + 1) of \(count)"
    }

    static func autoRerun(review: PullRequestReviewState) -> PullRequestDetailsModel.AutoRerun? {
        if let plan = review.autoRerunPlan {
            var model = PullRequestDetailsModel.AutoRerun(
                isOn: true,
                title: "Auto re-run \(plan.attempts) of \(plan.maxAttempts)",
                icon: "repeat.circle.fill",
                hint: "DevHub runs the failed CircleCI jobs again \(plan.onlyFlaky ? "when every failed test is flaky" : "each time a workflow fails"). \(CountText.count(plan.attemptsLeft, "re-run", "re-runs")) left. Click to stop.",
                choices: [],
                onlyFlaky: plan.onlyFlaky,
                onlyFlakyHint: onlyFlakyHint
            )
            model.add(review.autoRerunNotice)
            return model
        }
        guard review.hasCIProvider, let state = review.ciToolState, CIPolicy.installCommand(for: state) == nil else { return nil }
        var model = PullRequestDetailsModel.AutoRerun(
            isOn: false,
            title: "Auto re-run",
            icon: "repeat.circle",
            hint: "Run the failed CircleCI jobs again \(review.autoRerunOnlyFlaky ? "when every failed test is flaky" : "each time a workflow fails") (circleci workflow rerun --from-failed). DevHub checks every minute and tells you when the checks pass or when it stops.",
            choices: CIAutoRerunPolicy.attemptChoices.map { PullRequestDetailsModel.AutoRerun.Choice(count: $0, title: "Up to \(CountText.count($0, "time", "times"))") },
            onlyFlaky: review.autoRerunOnlyFlaky,
            onlyFlakyHint: onlyFlakyHint
        )
        model.add(review.autoRerunNotice)
        return model
    }

    static let ciDiagnosticsHint = "CI diagnostics for a bug report: the CircleCI commands DevHub ran with their output, the workflow states, the tool state and the recent CI failures. Project names, branches, logins, the home folder and the words of the anonymity list are replaced before the text leaves DevHub"

    static let onlyFlakyHint = "On: re-run confirmed flaky failures, unless the project allows one diagnostic re-run. Jobs without test results stop the plan. Off: re-run after every failure."

    static func commentBox(summary: PullRequestSummary, review: PullRequestReviewState, username: String?, words: CodeHostWords) -> PullRequestCommentBoxModel {
        let reference = words.reference(summary.iid)
        return PullRequestCommentBoxModel(
            requestID: summary.id,
            draft: review.commentDraft,
            placeholder: "Comment on \(reference)…",
            isBusy: review.isCommentBusy,
            canRequestChanges: summary.permissions.canRequestChanges && summary.state == .opened,
            requestChangesHint: "Send the comment as a review that asks for changes before \(reference) can merge",
            avatarName: username
        )
    }

    static func ciNotice(review: PullRequestReviewState) -> PullRequestDetailsModel.CINotice? {
        guard review.hasCIProvider, let state = review.ciToolState, let command = CIPolicy.installCommand(for: state) else { return nil }
        let text: String
        if state.isInstalled == false {
            text = "The circleci tool is not installed, so the CircleCI jobs show as links only."
        } else if let version = state.version, CIPolicy.isSupported(version: version) == false {
            text = "The circleci tool is version \(version); DevHub needs 1.0 or newer for the CircleCI jobs."
        } else {
            text = "The circleci tool is not logged in, so the CircleCI jobs show as links only."
        }
        return PullRequestDetailsModel.CINotice(text: text, command: command)
    }

    static let changedSinceReviewTag = TagModel("changed since review", tint: .orange, hint: "The diff of this file is not the one you reviewed")

    static func reviewNotice(review: PullRequestReviewState, words: CodeHostWords) -> PullRequestDetailsModel.ReviewNotice? {
        if let hostReview = review.hostReview, let commits = review.commitsSinceHostReview {
            return PullRequestDetailsModel.ReviewNotice(
                text: "\(CountText.count(commits, "commit")) since your review on \(words.hostTitle), \(hostReview.submittedAt.relativeDescription)",
                icon: "arrow.triangle.2.circlepath",
                tint: .orange,
                hint: "You reviewed this \(words.request) on \(words.hostTitle), and new commits came after it. DevHub did not save the files at that review, so it cannot mark which files changed. The marks come back after your next review in DevHub.",
                toggleTitle: nil
            )
        }
        guard let reviewedAt = review.reviewedAt else { return nil }
        let since = "since your review \(reviewedAt.relativeDescription)"
        let hint = "DevHub saved the diff of each file when you approved, commented, asked for changes or marked every file as viewed. It compares the \(words.request) with it, without asking \(words.hostTitle). Turn it off in Settings."
        guard review.changedSinceReview.isEmpty == false else {
            return PullRequestDetailsModel.ReviewNotice(text: "No file changed \(since)", icon: "checkmark.circle", tint: .green, hint: hint, toggleTitle: nil)
        }
        return PullRequestDetailsModel.ReviewNotice(
            text: "\(CountText.count(review.changedSinceReview.count, "file")) changed \(since)",
            icon: "arrow.triangle.2.circlepath",
            tint: .orange,
            hint: hint,
            toggleTitle: review.showsOnlyChangedSinceReview ? "Show All Files" : "Show Only These"
        )
    }

    static func hideSuggestion(_ paths: [String]) -> PullRequestDetailsModel.HideSuggestion? {
        guard paths.isEmpty == false else { return nil }
        let names = paths.prefix(3).map { ($0 as NSString).lastPathComponent }
        let rest = paths.count > 3 ? " and \(paths.count - 3) more" : ""
        return PullRequestDetailsModel.HideSuggestion(
            text: "\(CountText.count(paths.count, "file")) \(paths.count == 1 ? "looks" : "look") like tests, project files or lock files",
            actionTitle: paths.count == 1 ? "Hide It" : "Hide Them",
            hint: "Hide \(names.joined(separator: ", "))\(rest) in the requests of this project. \"Show N hidden\" lists them again.",
            paths: paths
        )
    }

    private static func hiddenFilesTitle(count: Int, shown: Bool) -> String? {
        guard count > 0 else { return nil }
        return shown ? "Hide \(count)" : "Show \(count) hidden"
    }

    private static func hiddenFilesHint(count: Int, shown: Bool) -> String {
        let reason = count == 1
            ? "1 file is hidden: you hid it, it is in a hidden group, or it matches git.pullRequests.hiddenFiles."
            : "\(count) files are hidden: you hid them, they are in a hidden group, or they match git.pullRequests.hiddenFiles."
        return shown ? "\(reason) Click to hide them again." : "\(reason) Click to show them."
    }

    private static func jobTitle(_ job: PipelineJob) -> String {
        job.stage.map { "\(job.name) (\($0))" } ?? job.name
    }

    private static func description(_ text: String, memo: PullRequestDetailsMemo?) -> AttributedString? {
        guard text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false else { return nil }
        return memo?.attributed(text) ?? CommentText.attributed(text)
    }
}
