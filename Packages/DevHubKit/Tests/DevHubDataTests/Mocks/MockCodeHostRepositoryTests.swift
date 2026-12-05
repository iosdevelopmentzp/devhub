import DevHubDomain
import Foundation
import Testing
import DevHubTestSupport
@testable import DevHubMocks

@Suite struct MockCodeHostRepositoryTests {
    @Test func answersTheRequestOfTheBranchWithItsPipeline() async throws {
        let status = try await MockCodeHostRepository().status(branch: "feature/ABC-2324-paid-call", repository: .gitLabSample)

        #expect(status.pullRequest?.iid == 1842)
        #expect(status.pullRequest?.state == .opened)
        #expect(status.pullRequest?.detailedStatus == .notApproved)
        #expect(status.pipeline?.status == .running)
    }

    @Test func aBranchWithoutARequestHasNone() async throws {
        let status = try await MockCodeHostRepository().status(branch: "feature", repository: .gitLabSample)

        #expect(status == PullRequestStatus(pullRequest: nil, pipeline: nil))
    }
}
