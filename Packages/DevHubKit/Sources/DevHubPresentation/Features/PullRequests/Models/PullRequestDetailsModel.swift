import Foundation
import DevHubDomain
import DevHubUI

struct PullRequestDetailsModel: Equatable {
    enum Content: Equatable {
        case loading
        case failure(String)
        case loaded(Loaded)
    }

    struct JobLink: Equatable, Hashable {
        var title: String
        var url: URL?
    }

    struct CINotice: Equatable {
        var text: String
        var command: String
    }

    struct HideSuggestion: Equatable {
        var text: String
        var actionTitle: String
        var hint: String
        var paths: [String]
    }

    struct ReviewNotice: Equatable {
        var text: String
        var icon: String
        var tint: Tint
        var hint: String
        var toggleTitle: String?
    }

    struct AutoRerun: Equatable {
        struct Choice: Equatable, Hashable {
            var count: Int
            var title: String
        }

        var isOn: Bool
        var title: String
        var icon: String
        var hint: String
        var choices: [Choice]
        var onlyFlaky: Bool
        var onlyFlakyTitle = "Only flaky failures"
        var onlyFlakyHint: String
        var notice: String?
        var noticeHint = ""
        var noticeTint = Tint.secondary
    }

    struct Loaded: Equatable {
        var anchors: [PullRequestDetailsAnchorChip]
        var attention: PullRequestDetailsAttention?
        var hasChecks: Bool
        var checksFoldedText: String?
        var stages: [FlowStep]
        var pipelineTag: TagModel?
        var pipelineURL: URL?
        var pipelineDurationText: String?
        var canCancelPipeline: Bool
        var ciNotice: CINotice?
        var failedJobs: [JobLink]
        var jobsTitle: String
        var jobGroups: [PipelineJobGroupModel]
        var autoRerun: AutoRerun?
        var ciDiagnosticsHint: String?
        var ciHistoryTitle: String?
        var showsCIHistory: Bool
        var ciHistory: [CIHistoryRowModel]
        var reviewLines: [PullRequestReviewLineModel]
        var description: AttributedString?
        var threadsTitle: String
        var threadCount: Int
        var threadsLaunch: AILaunchRequest?
        var threads: [ReviewThreadRowModel]
        var commentBox: PullRequestCommentBoxModel
        var filesTitle: String
        var fileCount: Int
        var filesStatsText: String
        var hiddenFilesTitle: String?
        var hiddenFilesHint: String?
        var hideSuggestion: HideSuggestion?
        var fileGroups: [PullRequestFileGroupChipModel]
        var reviewNotice: ReviewNotice?
        var people: PullRequestPeopleModel?
        var explain: PullRequestExplainModel
        var showsHiddenFiles: Bool
        var diffLayout: DiffLayout
        var isRefreshing: Bool
        var canExpandAllFiles: Bool
        var canCollapseAllFiles: Bool
        var hasThreadsInDiff: Bool
        var showsThreadsInDiff: Bool
        var find: DiffFindModel
        var files: [PullRequestFileRowModel]
    }

    var content: Content

    static let preview = PullRequestDetailsModel(
        content: .loaded(
            Loaded(
                anchors: PullRequestDetailsAnchorMapper.chips(threadCount: 1, hasChecks: true, fileCount: 1, words: .gitLab),
                attention: .preview,
                hasChecks: true,
                checksFoldedText: nil,
                stages: PipelineStageMapper.steps(for: [.preview, .previewCircleCI]),
                pipelineTag: TagModel("pipeline running", tint: .blue, systemImage: "play.circle.fill", hint: "Pipeline of the last commit. Click to open it."),
                pipelineURL: URL(string: "https://gitlab.com/example/app/-/pipelines/1842"),
                pipelineDurationText: "9 m 0 s",
                canCancelPipeline: true,
                ciNotice: nil,
                failedJobs: [],
                jobsTitle: "Pipeline 1 · 1 failed",
                jobGroups: [.preview, .previewCircleCI],
                autoRerun: AutoRerun(isOn: true, title: "Auto re-run 2 of 10", icon: "repeat.circle.fill", hint: "DevHub runs the failed CircleCI jobs again each time a workflow fails. 8 re-runs left. Click to stop.", choices: [], onlyFlaky: true, onlyFlakyHint: ""),
                ciDiagnosticsHint: PullRequestDetailsMapper.ciDiagnosticsHint,
                ciHistoryTitle: "Previous CircleCI runs 1",
                showsCIHistory: true,
                ciHistory: [.preview],
                reviewLines: [
                    .preview,
                    PullRequestReviewLineModel(id: "waiting", title: "Waiting for", people: [PullRequestReviewLineModel.Person(id: "sam", name: "sam", avatarName: "sam", systemImage: "hourglass", tint: .orange, hint: "Review requested from sam, no answer yet")]),
                ],
                description: AttributedString("Adds paid calls.\n\nTicket: ABC-2324"),
                threadsTitle: "Open threads 1",
                threadCount: 1,
                threadsLaunch: nil,
                threads: [.preview],
                commentBox: .preview,
                filesTitle: "Files 1 · +2 −1",
                fileCount: 1,
                filesStatsText: "+2 −1",
                hiddenFilesTitle: "Show 2 hidden",
                hiddenFilesHint: "2 files match git.pullRequests.hiddenFiles. Click to show them.",
                hideSuggestion: HideSuggestion(text: "2 files look like tests, project files or lock files", actionTitle: "Hide Them", hint: "Hide LoginTests.swift and project.pbxproj in the requests of this project", paths: ["AppTests/LoginTests.swift", "App.xcodeproj/project.pbxproj"]),
                fileGroups: [.preview, PullRequestFileGroupChipModel(id: "App", title: "App 3", icon: "eye", tint: .blue, isHidden: false, hint: "3 files are in the group App")],
                reviewNotice: ReviewNotice(text: "1 file changed since your review 2 hr. ago", icon: "arrow.triangle.2.circlepath", tint: .orange, hint: "DevHub saved the diff of each file at your last review.", toggleTitle: "Show Only These"),
                people: .preview,
                explain: .preview,
                showsHiddenFiles: false,
                diffLayout: .unified,
                isRefreshing: false,
                canExpandAllFiles: false,
                canCollapseAllFiles: true,
                hasThreadsInDiff: true,
                showsThreadsInDiff: true,
                find: .preview,
                files: [.preview]
            )
        )
    )
}
