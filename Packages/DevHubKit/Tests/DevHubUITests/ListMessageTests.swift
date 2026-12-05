import Testing
@testable import DevHubUI

@Suite struct ListMessageTests {
    @Test func noResultsQuotesTheFilterText() {
        let message = ListMessage.noResults(for: "ABC-26")

        #expect(message.title == "No results for \u{201C}ABC-26\u{201D}")
        #expect(message.systemImage == "magnifyingglass")
        #expect(message.description == "Check the spelling or try another filter.")
        #expect(message.actionTitle == nil)
    }

    @Test func failureOffersRetry() {
        let message = ListMessage.failure("Cannot read worktrees", description: "git failed") {}

        #expect(message.systemImage == "exclamationmark.triangle")
        #expect(message.actionTitle == "Retry")
        #expect(message.action != nil)
    }
}
