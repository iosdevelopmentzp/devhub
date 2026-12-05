import DevHubDomain
import Testing
@testable import DevHubMocks

@Suite struct MockDataBenchTests {
    @Test func specGivesFilesOfTheAskedLength() throws {
        let diffs = try #require(MockData.benchDiffs(spec: "3x50"))

        #expect(diffs.count == 3)
        #expect(diffs.allSatisfy { $0.diff.lines.count == 50 })
        #expect(Set(diffs.map(\.path)).count == 3)
    }

    @Test func countsMatchTheChangedLines() throws {
        let file = try #require(MockData.benchDiffs(spec: "1x200")?.first)

        #expect(file.additions == file.diff.lines.filter { $0.hasPrefix("+") }.count)
        #expect(file.deletions == file.diff.lines.filter { $0.hasPrefix("-") }.count)
        #expect(file.diff.lines.first?.hasPrefix("@@") == true)
    }

    @Test func malformedSpecGivesNothing() {
        #expect(MockData.benchDiffs(spec: "54") == nil)
        #expect(MockData.benchDiffs(spec: "0x300") == nil)
        #expect(MockData.benchDiffs(spec: "ax300") == nil)
    }
}
