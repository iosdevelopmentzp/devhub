import Testing
@testable import DevHubDomain

@Suite struct DiffAnalysisPolicyTests {
    private let diff = GitDiff(lines: ["diff --git a/x b/x", "@@ -4,2 +4,2 @@", " let a = 1", "-let b = 2", "+let b = 3"], droppedLines: 0, isBinary: false)

    @Test func headerLinesBeforeTheFirstHunkAreLeftOut() {
        #expect(DiffAnalysisPolicy.hunkLines(of: diff) == ["@@ -4,2 +4,2 @@", " let a = 1", "-let b = 2", "+let b = 3"])
        #expect(DiffAnalysisPolicy.hunkLines(of: GitDiff(lines: ["+a"], droppedLines: 0, isBinary: false)) == ["+a"])
    }

    @Test func theAnalysisHoldsTheNumbersOfEveryHunkLine() {
        let analysis = DiffAnalysisPolicy.analysis(of: diff, language: nil)

        #expect(analysis.numbers == DiffLineNumbering.numbers(for: DiffAnalysisPolicy.hunkLines(of: diff)))
        #expect(analysis.numbers.map(\.new) == [nil, 4, nil, 5])
    }

    @Test func emphasisPointsAtTheChangedWordsAfterThePrefix() throws {
        let ranges = try #require(DiffLineEmphasis.ranges(removed: "let b = 2", added: "let b = 3"))

        let emphasis = DiffAnalysisPolicy.emphasis(in: ["@@ -1 +1 @@", "-let b = 2", "+let b = 3"])

        #expect(ranges.removed.isEmpty == false)
        #expect(emphasis[1] == ranges.removed.map { ($0.lowerBound + 1)..<($0.upperBound + 1) })
        #expect(emphasis[2] == ranges.added.map { ($0.lowerBound + 1)..<($0.upperBound + 1) })
        #expect(emphasis[0] == nil)
    }

    @Test func linesWithoutAPairHaveNoEmphasis() {
        #expect(DiffAnalysisPolicy.emphasis(in: ["@@ -1 +1 @@", "+only added", " same"]).isEmpty)
    }

    @Test func tokensComeOnlyWithALanguage() {
        let lines = DiffAnalysisPolicy.hunkLines(of: diff)

        let colored = DiffAnalysisPolicy.analysis(of: diff, language: .swift)
        let plain = DiffAnalysisPolicy.analysis(of: diff, language: nil)

        #expect(colored.language == .swift)
        #expect(colored.tokens == DiffSyntaxPolicy.tokens(forHunkLines: lines, language: .swift))
        #expect(plain.language == nil)
        #expect(plain.tokens.isEmpty)
    }
}
