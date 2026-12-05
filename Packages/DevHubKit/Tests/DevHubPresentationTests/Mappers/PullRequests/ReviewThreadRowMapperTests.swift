import DevHubDomain
import Foundation
import Testing
@testable import DevHubPresentation

@Suite struct ReviewThreadRowMapperTests {
    @Test func threadOnALine() {
        let model = ReviewThreadRowMapper.model(
            for: ReviewThread(id: "1", noteID: 11, author: "sam", body: "Move", filePath: "App/Login.swift", line: 12, isOnOldLine: false, replies: [PullRequestNote(author: "me", body: "Done"), PullRequestNote(author: "sam", body: "Thanks")]),
            diffs: [login],
            context: context(),
            isBusy: false,
            isResolved: false,
            memo: nil
        )

        #expect(model.id == "1")
        #expect(model.author == "sam")
        #expect(model.location == "Login.swift:12")
        #expect(model.locationHint == "App/Login.swift:12")
        #expect(model.paragraphs == [CommentText.attributed("Move")])
        #expect(model.summary == "Move")
        #expect(model.repliesText == "2 replies")
        #expect(model.replies == [
            PullRequestNoteModel(id: 0, author: "me", timeText: nil, paragraphs: [CommentText.attributed("Done")], isOwn: true),
            PullRequestNoteModel(id: 1, author: "sam", timeText: nil, paragraphs: [CommentText.attributed("Thanks")], isOwn: false),
        ])
        #expect(model.canShowInDiff)
        #expect(model.noteURL == URL(string: "https://gitlab.example.com/team/app/-/merge_requests/7#note_11"))
        #expect(model.isOwn == false)
        #expect(model.hiddenRepliesTitle == nil)
        #expect(model.isResolved == false)
    }

    @Test func paragraphsSplitAtEmptyLinesAndKeepInlineMarkdown() {
        let model = ReviewThreadRowMapper.model(
            for: ReviewThread(id: "1", noteID: nil, author: "sam", body: "  Rename `x`.\nNow.\n\n\nIt is **unclear**.  ", filePath: nil, line: nil, isOnOldLine: false, replies: []),
            diffs: [],
            context: context(),
            isBusy: false,
            isResolved: false,
            memo: nil
        )

        #expect(model.paragraphs.map { String($0.characters) } == ["Rename x.\nNow.", "It is unclear."])
        #expect(model.paragraphs[0].runs.contains { $0.inlinePresentationIntent?.contains(.code) == true })
        #expect(model.paragraphs[1].runs.contains { $0.inlinePresentationIntent?.contains(.stronglyEmphasized) == true })
        #expect(model.summary == "Rename x.")
    }

    @Test func datesBecomeRelativeTexts() {
        let model = ReviewThreadRowMapper.model(
            for: ReviewThread(id: "1", noteID: nil, author: "sam", body: "Move", createdAt: Date(timeIntervalSinceNow: -3_600), filePath: nil, line: nil, isOnOldLine: false, replies: [PullRequestNote(author: "me", body: "Done", createdAt: .now)]),
            diffs: [],
            context: context(),
            isBusy: false,
            isResolved: false,
            memo: nil
        )

        #expect(model.timeText?.isEmpty == false)
        #expect(model.replies[0].timeText?.isEmpty == false)
    }

    @Test func generalThreadWithOneReply() {
        let model = ReviewThreadRowMapper.model(
            for: ReviewThread(id: "1", noteID: nil, author: "sam", body: "Move", filePath: nil, line: nil, isOnOldLine: false, replies: [PullRequestNote(author: "me", body: "Done")]),
            diffs: [login],
            context: context(),
            isBusy: false,
            isResolved: false,
            memo: nil
        )

        #expect(model.location == nil)
        #expect(model.locationHint == nil)
        #expect(model.repliesText == "1 reply")
        #expect(model.noteURL == nil)
        #expect(model.canShowInDiff == false)
    }

    @Test func fileWithoutLineAndNoReplies() {
        let model = ReviewThreadRowMapper.model(
            for: ReviewThread(id: "1", noteID: nil, author: "sam", body: "Move", filePath: "App/Login.swift", line: nil, isOnOldLine: false, replies: []),
            diffs: [login],
            context: context(),
            isBusy: false,
            isResolved: false,
            memo: nil
        )

        #expect(model.location == "Login.swift")
        #expect(model.repliesText == nil)
        #expect(model.canShowInDiff == false)
    }

    @Test func aFileOutsideTheDiffCannotBeShown() {
        let model = ReviewThreadRowMapper.model(
            for: ReviewThread(id: "1", noteID: nil, author: "sam", body: "Move", filePath: "App/Old.swift", line: 3, isOnOldLine: false, replies: []),
            diffs: [login],
            context: context(),
            isBusy: false,
            isResolved: false,
            memo: nil
        )

        #expect(model.canShowInDiff == false)
    }

    @Test func aLineOutsideTheDiffCannotBeShown() {
        let model = ReviewThreadRowMapper.model(
            for: ReviewThread(id: "1", noteID: nil, author: "sam", body: "Move", filePath: "App/Login.swift", line: 99, isOnOldLine: false, replies: []),
            diffs: [login],
            context: context(),
            isBusy: false,
            isResolved: false,
            memo: nil
        )

        #expect(model.canShowInDiff == false)
    }

    @Test func ownCommentsAreMarkedByTheLogin() {
        let thread = ReviewThread(id: "1", noteID: nil, author: "me", body: "Fixed", filePath: nil, line: nil, isOnOldLine: false, replies: [PullRequestNote(author: "sam", body: "Thanks")])

        let mine = ReviewThreadRowMapper.model(for: thread, diffs: [], context: context(username: "me"), isBusy: false, isResolved: false, memo: nil)
        let unknown = ReviewThreadRowMapper.model(for: thread, diffs: [], context: context(username: nil), isBusy: false, isResolved: false, memo: nil)
        let empty = ReviewThreadRowMapper.model(for: thread, diffs: [], context: context(username: ""), isBusy: false, isResolved: false, memo: nil)

        #expect(mine.isOwn)
        #expect(mine.replies.map(\.isOwn) == [false])
        #expect(unknown.isOwn == false)
        #expect(empty.isOwn == false)
    }

    @Test(arguments: [(0, nil), (1, nil), (3, nil), (4, "Show 4 replies"), (9, "Show 9 replies")] as [(Int, String?)])
    func repliesShowAtOnceUpToThree(count: Int, hiddenTitle: String?) {
        let replies = (0..<count).map { PullRequestNote(author: "sam", body: "Reply \($0)") }

        let model = ReviewThreadRowMapper.model(for: ReviewThread(id: "1", noteID: nil, author: "kim", body: "Move", filePath: nil, line: nil, isOnOldLine: false, replies: replies), diffs: [], context: context(), isBusy: false, isResolved: false, memo: nil)

        #expect(model.hiddenRepliesTitle == hiddenTitle)
        #expect(model.replies.count == count)
    }

    @Test func anOpenThreadOfAnOpenRequestCarriesItsLaunchWithTheDiffLines() throws {
        let thread = ReviewThread(id: "t1", noteID: 11, author: "sam", body: "Move", filePath: "App/Login.swift", line: 12, isOnOldLine: false, replies: [])

        let model = ReviewThreadRowMapper.model(for: thread, diffs: [login], context: context(), isBusy: false, isResolved: false, memo: nil)

        let launch = try #require(model.launch)
        #expect(launch.touchpoint == .reviewThread)
        #expect(launch.checkout == .branch("x"))
        #expect(launch.subject == "!7")
        #expect(launch.values["file"] == "App/Login.swift")
        #expect(launch.values["line"] == "12")
        #expect(launch.values["comment_url"] == "https://gitlab.example.com/team/app/-/merge_requests/7#note_11")
        #expect(launch.facts == .reviewThreads(AILaunchReviewFacts(reference: "!7", title: "ABC-5: Login", sourceBranch: "x", targetBranch: "dev", url: "https://gitlab.example.com/team/app/-/merge_requests/7", threads: [thread])))
        #expect(launch.attachments.map(\.kind) == [.diffLines, .links])
        #expect(launch.attachments.first?.content == .lines(["@@ -10,2 +10,3 @@", " a", " b", "+c"]))
    }

    @Test func noLaunchOnAResolvedThreadOrAClosedRequest() {
        let thread = ReviewThread(id: "t1", noteID: 11, author: "sam", body: "Move", filePath: "App/Login.swift", line: 12, isOnOldLine: false, replies: [])
        let merged = PullRequestSummaryFixture.request(iid: 7, source: "x", state: .merged)

        let resolved = ReviewThreadRowMapper.model(for: thread, diffs: [login], context: context(), isBusy: false, isResolved: true, memo: nil)
        let closed = ReviewThreadRowMapper.model(for: thread, diffs: [login], context: ReviewThreadContext(summary: merged, username: nil, words: .gitLab), isBusy: false, isResolved: false, memo: nil)

        #expect(resolved.isResolved)
        #expect(resolved.launch == nil)
        #expect(closed.launch == nil)
    }

    @Test func aThreadOutsideTheDiffLaunchesWithoutDiffLines() throws {
        let thread = ReviewThread(id: "t1", noteID: nil, author: "sam", body: "Move", filePath: "App/Old.swift", line: 3, isOnOldLine: false, replies: [])

        let model = ReviewThreadRowMapper.model(for: thread, diffs: [login], context: context(), isBusy: false, isResolved: false, memo: nil)

        let launch = try #require(model.launch)
        #expect(launch.attachments.map(\.kind) == [.links])
        #expect(launch.attachments.first?.content == .link("https://gitlab.example.com/team/app/-/merge_requests/7"))
    }

    private func context(username: String? = "me") -> ReviewThreadContext {
        ReviewThreadContext(summary: PullRequestSummaryFixture.request(iid: 7, source: "x", state: .opened), username: username, words: .gitLab)
    }

    private let login = PullRequestFileDiff(
        oldPath: "App/Login.swift",
        path: "App/Login.swift",
        kind: .modified,
        additions: 1,
        deletions: 0,
        diff: GitDiff(lines: ["@@ -10,2 +10,3 @@", " a", " b", "+c"], droppedLines: 0, isBinary: false),
        isTooLarge: false
    )
}
