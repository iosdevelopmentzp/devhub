import DevHubDomain
import Testing
@testable import DevHubMocks

@Suite struct MockWorktreeRepositoryTests {
    private let repository = MockWorktreeRepository()

    @Test func answersCannedData() async throws {
        #expect(try await repository.list(projectPath: "~/App", settings: .standard) == MockData.worktrees)
        #expect(await repository.baseBranch(projectPath: "~/App", remote: "upstream") == "upstream/main")
        try await repository.deleteBranch("old", projectPath: "~/App")
        try await repository.prune(projectPath: "~/App")
    }

    @Test func statusOfACheckoutComesFromTheList() async throws {
        let main = try #require(MockData.worktrees.first)

        let status = try await repository.status(of: main.path, settings: .standard)

        #expect(status.branch == main.branch)
        #expect(status.local.changedFiles == main.changedFiles)
        #expect(status.local.aheadOfBase == main.aheadOfBase)
    }

    @Test func statusOfAnUnknownFolderThrows() async {
        await #expect(throws: WorktreeError.self) {
            try await repository.status(of: "/nowhere", settings: .standard)
        }
    }
}
