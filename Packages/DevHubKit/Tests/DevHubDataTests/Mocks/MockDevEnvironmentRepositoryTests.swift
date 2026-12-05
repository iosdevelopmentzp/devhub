import DevHubDomain
import Testing
@testable import DevHubMocks

@Suite struct MockDevEnvironmentRepositoryTests {
    private let repository = MockDevEnvironmentRepository()

    @Test func answersOnlyTheAskedFolders() async {
        let asked = Array(MockData.devEnvironmentFolders.keys.sorted().prefix(1))

        let folders = await repository.folders(asked + ["/not/in/the/mock"])

        #expect(Array(folders.keys) == asked)
    }

    @Test func answersTheMockShellFilesAndDeveloperDirectory() async {
        #expect(await repository.shellFiles(for: .zsh) == MockData.devEnvironmentShellFiles)
        #expect(await repository.developerDirectory() == MockData.devEnvironmentDeveloperDirectory)
    }
}
