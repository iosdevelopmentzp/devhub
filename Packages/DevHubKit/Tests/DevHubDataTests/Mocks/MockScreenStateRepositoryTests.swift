import DevHubDomain
import Testing
@testable import DevHubMocks

@Suite struct MockScreenStateRepositoryTests {
    @Test func reportsAnActiveScreen() async {
        var iterator = MockScreenStateRepository().states().makeAsyncIterator()

        #expect(await iterator.next() == .active)
    }
}
