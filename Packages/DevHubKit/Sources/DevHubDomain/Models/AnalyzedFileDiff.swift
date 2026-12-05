import Foundation

package struct AnalyzedFileDiff: Hashable, Sendable {
    package let file: PullRequestFileDiff
    package let analysis: DiffAnalysis

    package init(file: PullRequestFileDiff, analysis: DiffAnalysis) {
        self.file = file
        self.analysis = analysis
    }
}
