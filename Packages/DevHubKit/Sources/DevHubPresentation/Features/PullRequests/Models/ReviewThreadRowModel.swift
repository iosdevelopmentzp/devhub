import Foundation
import DevHubDomain

struct ReviewThreadRowModel: Identifiable, Equatable {
    let id: String
    var author: String
    var timeText: String?
    var location: String?
    var locationHint: String?
    var paragraphs: [AttributedString]
    var summary: String
    var repliesText: String?
    var replies: [PullRequestNoteModel]
    var filePath: String?
    var line: Int?
    var isOnOldLine: Bool
    var canShowInDiff: Bool
    var noteURL: URL?
    var isBusy: Bool
    var isOwn = false
    var hiddenRepliesTitle: String? = nil
    var isResolved = false
    var launch: AILaunchRequest? = nil

    static let preview = ReviewThreadRowModel(
        id: "1",
        author: "sam",
        timeText: "3 hr. ago",
        location: "CallPresenter.swift:42",
        locationHint: "ExampleUI/Calls/CallPresenter.swift:42",
        paragraphs: [CommentText.attributed("Please move this check into the presenter."), CommentText.attributed("The view should not know about `isPaid`; the presenter already has the account state.")],
        summary: "Please move this check into the presenter.",
        repliesText: "2 replies",
        replies: [
            PullRequestNoteModel(id: 0, author: "alex", timeText: "2 hr. ago", paragraphs: [CommentText.attributed("Done in the next commit.")], isOwn: true),
            PullRequestNoteModel(id: 1, author: "sam", timeText: "1 hr. ago", paragraphs: [CommentText.attributed("Thanks!")]),
        ],
        filePath: "ExampleUI/Calls/CallPresenter.swift",
        line: 42,
        isOnOldLine: false,
        canShowInDiff: true,
        noteURL: URL(string: "https://gitlab.com/example/app/-/merge_requests/1842#note_501"),
        isBusy: false
    )
}
