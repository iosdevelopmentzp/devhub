import Foundation

package struct DiffAnalysis: Hashable, Sendable {
    package let numbers: [DiffLineNumbers]
    package let emphasis: [Int: [Range<Int>]]
    package let language: SyntaxLanguage?
    package let tokens: [[SyntaxToken]]

    package init(numbers: [DiffLineNumbers], emphasis: [Int: [Range<Int>]], language: SyntaxLanguage?, tokens: [[SyntaxToken]]) {
        self.numbers = numbers
        self.emphasis = emphasis
        self.language = language
        self.tokens = tokens
    }
}
