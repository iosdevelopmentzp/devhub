import DevHubDomain
import Testing
@testable import DevHubPresentation

@Suite struct PullRequestDetailsMemoTests {
    private let file = PullRequestDiffFixture.file(["@@ -1,2 +1,2 @@", " let a = 1", "-let b = 2", "+let b = 3"])

    @Test func aDiffModelIsBuiltOnceAndMatchesTheMapper() {
        let memo = PullRequestDetailsMemo()

        let first = memo.diffModel(for: file, language: .swift, find: .initial)
        let second = memo.diffModel(for: file, language: .swift, find: .initial)

        #expect(first == DiffMapper.model(for: file.diff, language: .swift))
        #expect(PullRequestDiffFixture.storage(of: first) == PullRequestDiffFixture.storage(of: second))
    }

    @Test func anotherDiffOrLanguageBuildsANewModel() {
        let memo = PullRequestDetailsMemo()
        let edited = PullRequestDiffFixture.file(["@@ -1,2 +1,2 @@", " let a = 1", "-let b = 2", "+let b = 4"])
        _ = memo.diffModel(for: file, language: .swift, find: .initial)

        #expect(memo.diffModel(for: edited, language: .swift, find: .initial) == DiffMapper.model(for: edited.diff, language: .swift))
        #expect(memo.diffModel(for: edited, language: nil, find: .initial) == DiffMapper.model(for: edited.diff, language: nil))
    }

    @Test func findMarksTheLinesAndOnlyItsOwnFileGetsTheCurrentMatch() throws {
        let memo = PullRequestDetailsMemo()
        let base = memo.diffModel(for: file, language: nil, find: .initial)
        let lines = try #require(PullRequestDiffFixture.lines(of: base))
        let current = DiffFindMatch(path: file.path, lineID: 1, range: 1..<4, line: 1, isOld: false)
        let elsewhere = DiffFindMatch(path: "Other.swift", lineID: 1, range: 1..<4, line: 1, isOld: false)

        let own = memo.diffModel(for: file, language: nil, find: DiffFindState(query: "let", current: current))
        let other = memo.diffModel(for: file, language: nil, find: DiffFindState(query: "let", current: elsewhere))
        let cleared = memo.diffModel(for: file, language: nil, find: .initial)

        #expect(own == .lines(DiffFindPolicy.marked(lines, path: file.path, find: DiffFindState(query: "let", current: current)), droppedNote: nil))
        #expect(other == .lines(DiffFindPolicy.marked(lines, path: file.path, find: DiffFindState(query: "let", current: nil)), droppedNote: nil))
        #expect(cleared == base)
        #expect(PullRequestDiffFixture.storage(of: cleared) == PullRequestDiffFixture.storage(of: base))
    }

    @Test func preparedAnalysesAreUsedAndOnlyChangedFilesAreMissing() async {
        let memo = PullRequestDetailsMemo()
        let edited = PullRequestDiffFixture.file(["@@ -1,2 +1,2 @@", " let a = 1", "-let b = 2", "+let b = 4"])
        let tooLarge = PullRequestFileDiff(oldPath: "Big.swift", path: "Big.swift", kind: .modified, additions: 0, deletions: 0, diff: GitDiff(lines: [], droppedLines: 0, isBinary: false), isTooLarge: true)
        let binary = PullRequestFileDiff(oldPath: "a.png", path: "a.png", kind: .added, additions: 0, deletions: 0, diff: GitDiff(lines: [], droppedLines: 0, isBinary: true), isTooLarge: false)

        memo.keep(await PullRequestDetailsMemo.analyses(of: memo.missingAnalyses(in: [file, tooLarge, binary])))

        #expect(memo.analysisCount == 1)
        #expect(memo.missingAnalyses(in: [file, tooLarge, binary]).isEmpty)
        #expect(memo.missingAnalyses(in: [edited]) == [edited])
        #expect(memo.diffModel(for: file, language: .swift, find: .initial) == DiffMapper.model(for: file.diff, language: .swift))
    }

    @Test func aPreparedExpansionIsKeptWithItsAnalysis() async {
        let memo = PullRequestDetailsMemo()
        let lines = ["let a = 1", "let b = 3", "let c = 4"]

        let prepared = await PullRequestDetailsMemo.expansion(of: file, fileLines: lines)
        memo.keepExpansion(of: file, fileLines: lines, prepared: prepared)

        #expect(prepared.file == DiffContextExpansion.expanded(file, fileLines: lines))
        #expect(memo.expanded(file, fileLines: lines) == prepared.file)
        #expect(memo.missingAnalyses(in: [prepared.file]).isEmpty)
        #expect(memo.diffModel(for: prepared.file, language: .swift, find: .initial) == DiffMapper.model(for: prepared.file.diff, language: .swift))
    }

    @Test func anExpansionWithoutPreparationMatchesThePolicy() {
        let memo = PullRequestDetailsMemo()
        let lines = ["let a = 1", "let b = 3", "let c = 4"]

        #expect(memo.expanded(file, fileLines: lines) == DiffContextExpansion.expanded(file, fileLines: lines))
        #expect(memo.expanded(file, fileLines: ["let a = 1", "let b = 3"]) == DiffContextExpansion.expanded(file, fileLines: ["let a = 1", "let b = 3"]))
    }

    @Test func findMatchesFollowTheQuery() {
        let memo = PullRequestDetailsMemo()

        #expect(memo.findMatches(in: file, query: "let") == DiffFindPolicy.matches(in: file.diff, path: file.path, query: "let"))
        #expect(memo.findMatches(in: file, query: "b =") == DiffFindPolicy.matches(in: file.diff, path: file.path, query: "b ="))
        #expect(memo.findMatches(in: file, query: "").isEmpty)
    }

    @Test func commentTextMatchesTheParserAfterTheLimitToo() {
        let memo = PullRequestDetailsMemo()

        for index in 0...PullRequestDetailsMemo.textLimit {
            _ = memo.attributed("Note \(index)")
        }

        #expect(memo.attributed("Use **bold** and `code`") == CommentText.attributed("Use **bold** and `code`"))
        #expect(memo.attributed("Note 3") == CommentText.attributed("Note 3"))
    }

    @Test func twoMemosAreEqualOnlyWhenTheyAreTheSameObject() {
        let memo = PullRequestDetailsMemo()

        #expect(memo == memo)
        #expect(memo != PullRequestDetailsMemo())
    }
}
