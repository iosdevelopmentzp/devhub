import DevHubDomain
import Foundation
import Testing
@testable import DevHubMocks

@Suite struct MockClipboardRepositoryTests {
    @Test func theStreamEndsAtOnceAndTheAppsComeFromTheSamples() async {
        let repository = MockClipboardRepository()
        var captures = 0
        for await _ in repository.captures(ignoring: []) {
            captures += 1
        }

        let apps = await repository.runningApps()

        #expect(captures == 0)
        #expect(apps.map(\.name) == ["Terminal", "Xcode", "Preview"])
    }
}
