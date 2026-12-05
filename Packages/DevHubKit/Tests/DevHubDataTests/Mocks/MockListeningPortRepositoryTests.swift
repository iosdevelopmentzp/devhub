import DevHubDomain
import Testing
@testable import DevHubMocks

@Suite struct MockListeningPortRepositoryTests {
    @Test func answersTheMockPortsWithTheOwnPortOfDevHub() async throws {
        let repository = MockListeningPortRepository()

        let ports = try await repository.list()

        #expect(ports == MockData.listeningPorts)
        #expect(ports.contains { $0.pid == repository.ownProcessID })
    }
}
