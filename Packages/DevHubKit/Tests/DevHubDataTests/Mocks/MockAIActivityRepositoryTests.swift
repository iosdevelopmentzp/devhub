import DevHubDomain
import Testing
@testable import DevHubMocks

@Suite struct MockAIActivityRepositoryTests {
    @Test func yieldsOneWorkingAndOneWaitingSession() async throws {
        var iterator = MockAIActivityRepository().activities().makeAsyncIterator()

        let list = try #require(await iterator.next())

        #expect(list == MockData.aiActivities)
        #expect(list.map(\.state) == [.needsPermission, .working])
    }
}
