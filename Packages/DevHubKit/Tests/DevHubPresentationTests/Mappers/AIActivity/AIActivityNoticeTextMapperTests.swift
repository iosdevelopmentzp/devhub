import DevHubDomain
import Foundation
import Testing
@testable import DevHubPresentation

@Suite struct AIActivityNoticeTextMapperTests {
    @Test func aPermissionNamesTheToolTheSessionAndTheFolder() {
        let text = AIActivityNoticeTextMapper.text(for: .needsPermission(AIActivitySample.waiting))

        #expect(text == AIActivityNoticeText(style: .needsUser, title: "Claude Code needs your permission", body: "ABC-123 short title · example-app"))
    }

    @Test func aGuessSaysThatTheSessionMayWait() {
        var guess = AIActivitySample.waiting
        guess.isGuess = true

        let text = AIActivityNoticeTextMapper.text(for: .needsPermission(guess))

        #expect(text.style == .needsUser)
        #expect(text.title == "Claude Code may wait for you")
        #expect(text.body == "ABC-123 short title · example-app. A tool call has had no output for 15 seconds.")
    }

    @Test func aQuestionOfCopilotWithTheFolderAsNameShowsTheNameOnce() {
        var asking = AIActivitySample.copilot
        asking.state = .needsAnswer

        let text = AIActivityNoticeTextMapper.text(for: .needsAnswer(asking))

        #expect(text == AIActivityNoticeText(style: .needsUser, title: "Copilot CLI asked a question", body: "example-app"))
    }

    @Test func aFinishedTurnGivesItsLength() {
        let text = AIActivityNoticeTextMapper.text(for: .finished(AIActivitySample.finished))

        #expect(text == AIActivityNoticeText(style: .finished, title: "Claude Code finished", body: "ABC-123 short title · example-app · the turn took 4m"))
    }

    @Test func eachStyleHasItsSymbol() {
        #expect(AIActivityNoticeTextMapper.symbol(for: .needsUser) == .needsYou)
        #expect(AIActivityNoticeTextMapper.symbol(for: .finished) == .success)
        #expect(AIActivityNoticeTextMapper.symbol(for: .summary) == .aiSession)
    }

    @Test(arguments: [(1, "1 more AI session changed"), (4, "4 more AI sessions changed")])
    func theSummaryCountsTheRest(count: Int, title: String) {
        let text = AIActivityNoticeTextMapper.text(for: .more(count: count))

        #expect(text == AIActivityNoticeText(style: .summary, title: title, body: "Open the AI tab to see them."))
    }
}
