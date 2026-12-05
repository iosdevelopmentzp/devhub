import Foundation
import DevHubDomain
import DevHubUI

enum ReviewThreadRowMapper {

    static func model(for thread: ReviewThread, diffs: [PullRequestFileDiff], webURL: URL?, isBusy: Bool, memo: PullRequestDetailsMemo?) -> ReviewThreadRowModel {
        let fullLocation = thread.filePath.map { path in thread.line.map { "\(path):\($0)" } ?? path }
        let shortLocation = thread.filePath.map { path in
            let name = (path as NSString).lastPathComponent
            return thread.line.map { "\(name):\($0)" } ?? name
        }
        return ReviewThreadRowModel(
            id: thread.id,
            author: thread.author,
            timeText: thread.createdAt?.relativeDescription,
            location: shortLocation,
            locationHint: fullLocation,
            body: attributed(thread.body, memo: memo),
            repliesText: repliesText(thread.replyCount),
            replies: thread.replies.enumerated().map { PullRequestNoteModel(id: $0.offset, author: $0.element.author, timeText: $0.element.createdAt?.relativeDescription, body: attributed($0.element.body, memo: memo)) },
            filePath: thread.filePath,
            line: thread.line,
            isOnOldLine: thread.isOnOldLine,
            canShowInDiff: canShowInDiff(thread, diffs: diffs),
            noteURL: noteURL(thread, webURL: webURL),
            isBusy: isBusy
        )
    }

    private static func attributed(_ text: String, memo: PullRequestDetailsMemo?) -> AttributedString {
        memo?.attributed(text) ?? CommentText.attributed(text)
    }

    private static func canShowInDiff(_ thread: ReviewThread, diffs: [PullRequestFileDiff]) -> Bool {
        guard let path = thread.filePath, let line = thread.line, let file = diffs.first(where: { $0.path == path }) else { return false }
        return DiffLineLocator.index(ofLine: line, isOld: thread.isOnOldLine, in: file.diff.lines) != nil
    }

    private static func noteURL(_ thread: ReviewThread, webURL: URL?) -> URL? {
        guard let webURL, let noteID = thread.noteID else { return nil }
        return URL(string: "\(webURL.absoluteString)#note_\(noteID)")
    }

    private static func repliesText(_ count: Int) -> String? {
        switch count {
        case 0: nil
        case 1: "1 reply"
        default: "\(count) replies"
        }
    }
}
