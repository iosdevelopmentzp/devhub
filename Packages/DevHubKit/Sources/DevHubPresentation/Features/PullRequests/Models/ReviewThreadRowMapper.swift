import Foundation
import DevHubDomain
import DevHubUI

enum ReviewThreadRowMapper {
    static let visibleReplyLimit = 3

    static func model(for thread: ReviewThread, diffs: [PullRequestFileDiff], context: ReviewThreadContext, isBusy: Bool, isResolved: Bool, memo: PullRequestDetailsMemo?) -> ReviewThreadRowModel {
        let fullLocation = thread.filePath.map { path in thread.line.map { "\(path):\($0)" } ?? path }
        let shortLocation = thread.filePath.map { path in
            let name = (path as NSString).lastPathComponent
            return thread.line.map { "\(name):\($0)" } ?? name
        }
        let lineIndex = lineIndex(of: thread, in: diffs)
        let noteURL = noteURL(thread, webURL: context.summary.webURL)
        let body = paragraphs(thread.body, memo: memo)
        return ReviewThreadRowModel(
            id: thread.id,
            author: thread.author,
            timeText: thread.createdAt?.relativeDescription,
            location: shortLocation,
            locationHint: fullLocation,
            paragraphs: body,
            summary: CommentText.firstLine(body.first.map { String($0.characters) } ?? ""),
            repliesText: repliesText(thread.replyCount),
            replies: thread.replies.enumerated().map {
                PullRequestNoteModel(
                    id: $0.offset,
                    author: $0.element.author,
                    timeText: $0.element.createdAt?.relativeDescription,
                    paragraphs: paragraphs($0.element.body, memo: memo),
                    isOwn: isOwn($0.element.author, username: context.username)
                )
            },
            filePath: thread.filePath,
            line: thread.line,
            isOnOldLine: thread.isOnOldLine,
            canShowInDiff: lineIndex != nil,
            noteURL: noteURL,
            isBusy: isBusy,
            isOwn: isOwn(thread.author, username: context.username),
            hiddenRepliesTitle: thread.replyCount > visibleReplyLimit ? "Show \(thread.replyCount) replies" : nil,
            isResolved: isResolved,
            launch: launch(for: thread, lineIndex: lineIndex, diffs: diffs, noteURL: noteURL, context: context, isResolved: isResolved)
        )
    }

    private static func launch(for thread: ReviewThread, lineIndex: Int?, diffs: [PullRequestFileDiff], noteURL: URL?, context: ReviewThreadContext, isResolved: Bool) -> AILaunchRequest? {
        guard isResolved == false, context.summary.state == .opened else { return nil }
        let lines = lineIndex.flatMap { index in
            diffs.first { $0.path == thread.filePath }.map { ReviewThreadLaunchMapper.diffLines(at: index, in: $0.diff.lines) }
        } ?? []
        return ReviewThreadLaunchMapper.request(for: thread, diffLines: lines, noteURL: noteURL, summary: context.summary, words: context.words)
    }

    private static func isOwn(_ author: String, username: String?) -> Bool {
        guard let username, username.isEmpty == false else { return false }
        return author == username
    }

    private static func paragraphs(_ text: String, memo: PullRequestDetailsMemo?) -> [AttributedString] {
        CommentText.paragraphs(text).map { memo?.attributed($0) ?? CommentText.attributed($0) }
    }

    private static func lineIndex(of thread: ReviewThread, in diffs: [PullRequestFileDiff]) -> Int? {
        guard let path = thread.filePath, let line = thread.line, let file = diffs.first(where: { $0.path == path }) else { return nil }
        return DiffLineLocator.index(ofLine: line, isOld: thread.isOnOldLine, in: file.diff.lines)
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
