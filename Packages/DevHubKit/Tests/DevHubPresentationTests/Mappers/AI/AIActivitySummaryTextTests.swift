import Testing
@testable import DevHubPresentation

@Suite struct AIActivitySummaryTextTests {
    @Test func theToolbarCountsWorkingAndWaitingSessions() {
        let cases: [(Int, Int, String?)] = [
            (0, 0, nil),
            (2, 0, "2 working"),
            (0, 1, "1 waits"),
            (0, 3, "3 wait"),
            (2, 1, "2 working · 1 waits")
        ]

        for (working, waiting, text) in cases {
            #expect(AIActivitySummaryText.text(working: working, waiting: waiting) == text)
        }
    }
}
