import Foundation

package enum DiffAnalysisPolicy {

    package static func hunkLines(of diff: GitDiff) -> [String] {
        let headerEnd = diff.lines.firstIndex { $0.hasPrefix("@@") } ?? 0
        return Array(diff.lines[headerEnd...])
    }

    package static func analysis(of diff: GitDiff, language: SyntaxLanguage?) -> DiffAnalysis {
        analysis(ofHunkLines: hunkLines(of: diff), language: language)
    }

    package static func analysis(ofHunkLines lines: [String], language: SyntaxLanguage?) -> DiffAnalysis {
        DiffAnalysis(
            numbers: DiffLineNumbering.numbers(for: lines),
            emphasis: emphasis(in: lines),
            language: language,
            tokens: language.map { DiffSyntaxPolicy.tokens(forHunkLines: lines, language: $0) } ?? []
        )
    }

    package static func emphasis(in lines: [String]) -> [Int: [Range<Int>]] {
        var result: [Int: [Range<Int>]] = [:]
        for pair in DiffLineEmphasis.pairs(in: lines) {
            guard let ranges = DiffLineEmphasis.ranges(removed: String(lines[pair.removed].dropFirst()), added: String(lines[pair.added].dropFirst())) else { continue }
            result[pair.removed] = ranges.removed.map(shifted)
            result[pair.added] = ranges.added.map(shifted)
        }
        return result
    }

    private static func shifted(_ range: Range<Int>) -> Range<Int> {
        (range.lowerBound + 1)..<(range.upperBound + 1)
    }
}
