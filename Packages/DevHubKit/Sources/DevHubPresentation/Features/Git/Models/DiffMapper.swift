import Foundation
import DevHubDomain
import DevHubUI

enum DiffMapper {

    static let syntaxBackgroundOpacity = 0.14

    static func model(for diff: GitDiff?, language: SyntaxLanguage?) -> DiffModel {
        model(for: diff, language: language, memo: nil)
    }

    static func model(for diff: GitDiff?, language: SyntaxLanguage?, memo: DiffSyntaxMemo?) -> DiffModel {
        guard let diff else { return .loading }
        if let note = note(for: diff) {
            return .note(note)
        }
        let hunkLines = hunkLines(of: diff)
        let tokens = language.map { memo?.tokens(forHunkLines: hunkLines, language: $0) ?? DiffSyntaxPolicy.tokens(forHunkLines: hunkLines, language: $0) } ?? []
        let analysis = DiffAnalysis(numbers: DiffLineNumbering.numbers(for: hunkLines), emphasis: DiffAnalysisPolicy.emphasis(in: hunkLines), language: language, tokens: tokens)
        return lines(hunkLines, analysis: analysis, isColored: language != nil, droppedLines: diff.droppedLines)
    }

    static func model(for diff: GitDiff, analysis: DiffAnalysis, isColored: Bool) -> DiffModel {
        if let note = note(for: diff) {
            return .note(note)
        }
        return lines(hunkLines(of: diff), analysis: analysis, isColored: isColored, droppedLines: diff.droppedLines)
    }

    static func hunkLines(of diff: GitDiff) -> [String] {
        DiffAnalysisPolicy.hunkLines(of: diff)
    }

    static func shownText(_ text: String) -> String {
        text.isEmpty ? " " : text
    }

    static func line(id: Int, text: String, numbers: DiffLineNumbers) -> DiffLineModel {
        let shown = shownText(text)
        if text.hasPrefix("@@") {
            return DiffLineModel(id: id, text: shown, tint: .blue, foregroundOpacity: 1, backgroundOpacity: 0.06, oldNumber: nil, newNumber: nil)
        }
        if text.hasPrefix("+") {
            return DiffLineModel(id: id, text: shown, tint: .green, foregroundOpacity: 0.9, backgroundOpacity: 0.08, oldNumber: nil, newNumber: numbers.new)
        }
        if text.hasPrefix("-") {
            return DiffLineModel(id: id, text: shown, tint: .red, foregroundOpacity: 0.9, backgroundOpacity: 0.08, oldNumber: numbers.old, newNumber: nil)
        }
        return DiffLineModel(id: id, text: shown, tint: nil, foregroundOpacity: 0.8, backgroundOpacity: 0, oldNumber: numbers.old, newNumber: numbers.new)
    }

    private static func note(for diff: GitDiff) -> String? {
        if diff.isBinary {
            return "Binary file, no text diff"
        }
        if diff.lines.allSatisfy(\.isEmpty) {
            return "No text changes. Only the file mode or an empty file changed."
        }
        return nil
    }

    private static func lines(_ hunkLines: [String], analysis: DiffAnalysis, isColored: Bool, droppedLines: Int) -> DiffModel {
        var lines = zip(hunkLines, analysis.numbers).enumerated().map { offset, pair in
            line(id: offset, text: pair.0, numbers: pair.1)
        }
        for (index, ranges) in analysis.emphasis where lines.indices.contains(index) {
            lines[index].emphasis = ranges
        }
        if isColored, analysis.tokens.count == lines.count {
            for index in lines.indices where hunkLines[index].hasPrefix("@@") == false {
                lines[index].syntax = DiffSyntaxMapper.spans(for: analysis.tokens[index])
                lines[index].hasSyntaxColors = true
                if lines[index].tint != nil {
                    lines[index].backgroundOpacity = syntaxBackgroundOpacity
                }
            }
        }
        return .lines(lines, droppedNote: droppedLines > 0 ? "… \(droppedLines) more lines not shown" : nil)
    }
}
