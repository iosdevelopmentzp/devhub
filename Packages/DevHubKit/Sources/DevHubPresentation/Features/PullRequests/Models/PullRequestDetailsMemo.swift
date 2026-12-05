import Foundation
import DevHubDomain

@MainActor
final class PullRequestDetailsMemo: Equatable {
    private struct FileKey: Hashable {
        let id: PullRequestFileDiff.ID
        let lineCount: Int

        init(_ file: PullRequestFileDiff) {
            id = file.id
            lineCount = file.diff.lines.count
        }
    }

    private struct Analysis {
        let diff: GitDiff
        let value: DiffAnalysis
    }

    private struct Model {
        let diff: GitDiff
        let language: SyntaxLanguage?
        let find: DiffFindState
        let value: DiffModel
    }

    private struct Expansion {
        let diff: GitDiff
        let fileLines: [String]
        let value: PullRequestFileDiff
    }

    private struct Matches {
        let diff: GitDiff
        let query: String
        let value: [DiffFindMatch]
    }

    private var analyses: [FileKey: Analysis] = [:]
    private var bases: [FileKey: Model] = [:]
    private var models: [FileKey: Model] = [:]
    private var expansions: [PullRequestFileDiff.ID: Expansion] = [:]
    private var matches: [FileKey: Matches] = [:]
    private var texts: [String: AttributedString] = [:]

    static let textLimit = 512

    nonisolated static func == (lhs: PullRequestDetailsMemo, rhs: PullRequestDetailsMemo) -> Bool {
        lhs === rhs
    }

    @concurrent
    nonisolated static func analyses(of files: [PullRequestFileDiff]) async -> [AnalyzedFileDiff] {
        files.map { AnalyzedFileDiff(file: $0, analysis: DiffAnalysisPolicy.analysis(of: $0.diff, language: SyntaxLanguage.language(forPath: $0.path))) }
    }

    @concurrent
    nonisolated static func expansion(of file: PullRequestFileDiff, fileLines: [String]) async -> AnalyzedFileDiff {
        let expanded = DiffContextExpansion.expanded(file, fileLines: fileLines)
        return AnalyzedFileDiff(file: expanded, analysis: DiffAnalysisPolicy.analysis(of: expanded.diff, language: SyntaxLanguage.language(forPath: file.path)))
    }

    var analysisCount: Int {
        analyses.count
    }

    func missingAnalyses(in files: [PullRequestFileDiff]) -> [PullRequestFileDiff] {
        files.filter { file in
            guard file.isTooLarge == false, file.diff.isBinary == false else { return false }
            return analyses[FileKey(file)]?.diff != file.diff
        }
    }

    func keep(_ prepared: [AnalyzedFileDiff]) {
        for item in prepared {
            analyses[FileKey(item.file)] = Analysis(diff: item.file.diff, value: item.analysis)
        }
    }

    func keepExpansion(of file: PullRequestFileDiff, fileLines: [String], prepared: AnalyzedFileDiff) {
        expansions[file.id] = Expansion(diff: file.diff, fileLines: fileLines, value: prepared.file)
        keep([prepared])
    }

    func expanded(_ file: PullRequestFileDiff, fileLines: [String]) -> PullRequestFileDiff {
        if let known = expansions[file.id], known.fileLines == fileLines, known.diff == file.diff {
            return known.value
        }
        let expanded = DiffContextExpansion.expanded(file, fileLines: fileLines)
        expansions[file.id] = Expansion(diff: file.diff, fileLines: fileLines, value: expanded)
        return expanded
    }

    func diffModel(for file: PullRequestFileDiff, language: SyntaxLanguage?, find: DiffFindState) -> DiffModel {
        let key = FileKey(file)
        let ownFind = DiffFindState(query: find.query, current: find.current?.path == file.path ? find.current : nil)
        if let known = models[key], known.find == ownFind, known.language == language, known.diff == file.diff {
            return known.value
        }
        let base = baseModel(for: file, key: key, language: language)
        let value = ownFind.query.isEmpty ? base : marked(base, path: file.path, find: ownFind)
        models[key] = Model(diff: file.diff, language: language, find: ownFind, value: value)
        return value
    }

    func findMatches(in file: PullRequestFileDiff, query: String) -> [DiffFindMatch] {
        let key = FileKey(file)
        if let known = matches[key], known.query == query, known.diff == file.diff {
            return known.value
        }
        let value = DiffFindPolicy.matches(in: file.diff, path: file.path, query: query)
        matches[key] = Matches(diff: file.diff, query: query, value: value)
        return value
    }

    func attributed(_ text: String) -> AttributedString {
        if let known = texts[text] {
            return known
        }
        if texts.count >= Self.textLimit {
            texts = [:]
        }
        let value = CommentText.attributed(text)
        texts[text] = value
        return value
    }

    private func baseModel(for file: PullRequestFileDiff, key: FileKey, language: SyntaxLanguage?) -> DiffModel {
        if let known = bases[key], known.language == language, known.diff == file.diff {
            return known.value
        }
        let value = DiffMapper.model(for: file.diff, analysis: analysis(for: file, key: key, language: language), isColored: language != nil)
        bases[key] = Model(diff: file.diff, language: language, find: .initial, value: value)
        return value
    }

    private func analysis(for file: PullRequestFileDiff, key: FileKey, language: SyntaxLanguage?) -> DiffAnalysis {
        if let known = analyses[key], known.diff == file.diff, language == nil || known.value.language == language {
            return known.value
        }
        let value = DiffAnalysisPolicy.analysis(of: file.diff, language: language)
        analyses[key] = Analysis(diff: file.diff, value: value)
        return value
    }

    private func marked(_ model: DiffModel, path: String, find: DiffFindState) -> DiffModel {
        guard case .lines(let lines, let droppedNote) = model else { return model }
        return .lines(DiffFindPolicy.marked(lines, path: path, find: find), droppedNote: droppedNote)
    }
}
