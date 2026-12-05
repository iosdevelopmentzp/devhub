import DevHubDomain
@testable import DevHubPresentation

enum PullRequestDiffFixture {
    static func file(_ lines: [String]) -> PullRequestFileDiff {
        PullRequestFileDiff(oldPath: "App/a.swift", path: "App/a.swift", kind: .modified, additions: 1, deletions: 1, diff: GitDiff(lines: lines, droppedLines: 0, isBinary: false), isTooLarge: false)
    }

    static func lines(of model: DiffModel) -> [DiffLineModel]? {
        guard case .lines(let lines, _) = model else { return nil }
        return lines
    }

    static func storage(of model: DiffModel) -> Int? {
        lines(of: model)?.withUnsafeBufferPointer { $0.baseAddress.map { Int(bitPattern: $0) } }
    }
}
