import DevHubDomain
import Testing
@testable import DevHubPresentation

@Suite struct PullRequestDetailsAnchorMapperTests {
    @Test func theChipsNameTheSectionsWithTheirCounts() {
        let chips = PullRequestDetailsAnchorMapper.chips(threadCount: 2, hasChecks: true, fileCount: 7, words: .gitLab)

        #expect(chips.map(\.id) == [.overview, .conversation, .checks, .files])
        #expect(chips.map(\.title) == ["Overview", "Conversation", "Pipeline", "Files"])
        #expect(chips.map(\.count) == [nil, "2", nil, "7"])
    }

    @Test func noThreadsNoCountAndNoChecksNoChip() {
        let chips = PullRequestDetailsAnchorMapper.chips(threadCount: 0, hasChecks: false, fileCount: 0, words: .gitHub)

        #expect(chips.map(\.id) == [.overview, .conversation, .files])
        #expect(chips.map(\.count) == [nil, nil, "0"])
    }

    @Test func everyAnchorHasItsOwnScrollID() {
        #expect(Set(PullRequestDetailsAnchor.allCases.map(\.scrollID)).count == PullRequestDetailsAnchor.allCases.count)
    }
}
