import DevHubDomain
import Foundation
import Testing
@testable import DevHubMocks

@Suite struct MockGitRepositoryTests {
    private let repository = MockGitRepository()

    @Test func answersCannedState() async throws {
        let state = try await repository.state(checkoutPath: "~/App", mainPath: "~/App", settings: .standard)

        #expect(state.snapshot.branch == "feature/ABC-2324-paid-call")
        #expect(state.snapshot.baseBranch == "origin/dev")
        #expect(state.localBranches.count == 4)
        #expect(state.localBranches.first?.worktreePath == "~/App")
        #expect(state.remoteBranches.count == 3)
        #expect(state.history.count == 2)
    }

    @Test func answersTheAuthorsOfEachTip() async throws {
        let authors = try await repository.branchAuthors(tips: ["0362516c73ac02ae16961be5dce11137392a397a", "unknown", "unknown"], base: "origin/dev", in: "~/App")

        #expect(authors["0362516c73ac02ae16961be5dce11137392a397a"]?.count == 2)
        #expect(authors["unknown"] == [])
        #expect(await repository.userEmail(in: "~/App") == MockData.myEmail)
    }

    @Test func answersWebURL() async {
        #expect(await repository.webURL(checkoutPath: "~/App", remote: "origin") == URL(string: "https://gitlab.com/example/app"))
    }
}
