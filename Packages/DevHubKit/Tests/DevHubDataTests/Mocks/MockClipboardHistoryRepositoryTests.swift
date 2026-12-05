import DevHubDomain
import Foundation
import Testing
@testable import DevHubMocks

@Suite struct MockClipboardHistoryRepositoryTests {
    @Test func yieldsTheSampleItemsWithAPinnedTextAndAnImage() async throws {
        var iterator = MockClipboardHistoryRepository().changes().makeAsyncIterator()

        let history = try #require(await iterator.next())

        #expect(history.items == MockData.clipboardItems)
        #expect(history.items.contains { $0.isPinned && $0.kind == .text })
        #expect(history.items.contains { $0.kind == .image })
        #expect(history.skipped == [.secret: 2])
    }
}
