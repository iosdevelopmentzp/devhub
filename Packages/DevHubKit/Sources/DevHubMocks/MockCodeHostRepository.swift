import Foundation
import DevHubDomain

struct MockCodeHostRepository: CodeHostRepository {

    func status(branch: String, repository: CodeHost) async throws -> PullRequestStatus {
        guard let request = MockData.pullRequests.first(where: { $0.sourceBranch == branch }) else {
            return PullRequestStatus(pullRequest: nil, pipeline: nil)
        }
        return PullRequestStatus(
            pullRequest: PullRequestInfo(
                iid: request.iid,
                title: request.title,
                state: request.state,
                isDraft: request.isDraft,
                webURL: request.webURL,
                author: request.author,
                hasConflicts: request.hasConflicts,
                detailedStatus: request.detailedStatus,
                targetBranch: request.targetBranch
            ),
            pipeline: request.pipeline
        )
    }

    func list(_ query: PullRequestQuery, after cursor: String?, repository: CodeHost) async throws -> PullRequestList {
        try? await Task.sleep(for: .milliseconds(300))
        guard cursor == nil else { return PullRequestList(username: MockData.gitLabUsername, requests: [], totalCount: 0) }
        let requests = MockData.pullRequests.filter { request in
            switch query.scope {
            case .mine: if request.author != MockData.gitLabUsername { return false }
            case .reviewing: return ReviewQueuePolicy.needsMyReview(request, reviewer: ReviewerIdentity(username: MockData.gitLabUsername))
            case .assigned: return false
            case .all: break
            }
            switch query.state {
            case .opened: return request.state == .opened
            case .merged: return request.state == .merged
            case .closed: return request.state == .closed
            case .all: return true
            }
        }
        return PullRequestList(username: MockData.gitLabUsername, requests: requests, totalCount: requests.count)
    }

    func openRequests(repository: CodeHost) async throws -> PullRequestList {
        try await list(PullRequestQuery(scope: .all, state: .opened, pageSize: GitSettingsPolicy.defaultPageSize), after: nil, repository: repository)
    }

    func details(iid: Int, repository: CodeHost) async throws -> PullRequestDetails {
        try? await Task.sleep(for: .milliseconds(300))
        return MockData.pullRequestDetails
    }

    func diffs(iid: Int, repository: CodeHost) async throws -> [PullRequestFileDiff] {
        try? await Task.sleep(for: .milliseconds(300))
        return MockData.pullRequestDiffs
    }

    func approve(iid: Int, repository: CodeHost) async throws {
        try? await Task.sleep(for: .milliseconds(300))
    }

    func unapprove(iid: Int, repository: CodeHost) async throws {
        try? await Task.sleep(for: .milliseconds(300))
    }

    func setDraft(iid: Int, isDraft: Bool, repository: CodeHost) async throws {
        try? await Task.sleep(for: .milliseconds(300))
    }

    func rebase(iid: Int, repository: CodeHost) async throws {
        try? await Task.sleep(for: .milliseconds(300))
    }

    func retryPipeline(id: Int, repository: CodeHost) async throws {
        try? await Task.sleep(for: .milliseconds(300))
    }

    func merge(iid: Int, squash: Bool, removeSourceBranch: Bool, repository: CodeHost) async throws {
        try? await Task.sleep(for: .milliseconds(300))
    }

    func setAutoMerge(iid: Int, sha: String, squash: Bool, removeSourceBranch: Bool, repository: CodeHost) async throws {
        try? await Task.sleep(for: .milliseconds(300))
    }

    func cancelAutoMerge(iid: Int, repository: CodeHost) async throws {
        try? await Task.sleep(for: .milliseconds(300))
    }

    func cancelPipeline(id: Int, repository: CodeHost) async throws {
        try? await Task.sleep(for: .milliseconds(300))
    }

    func create(_ request: NewPullRequest, repository: CodeHost) async throws -> PullRequestSummary {
        try? await Task.sleep(for: .milliseconds(300))
        return MockData.pullRequests[0]
    }

    func labels(repository: CodeHost) async throws -> [String] {
        ["bugfix", "feature", "tech", "release"]
    }

    func people(repository: CodeHost) async throws -> [String] {
        try? await Task.sleep(for: .milliseconds(200))
        return MockData.people
    }

    func teams(repository: CodeHost) async throws -> [String] {
        try? await Task.sleep(for: .milliseconds(200))
        return MockData.teams
    }

    func myTeams(repository: CodeHost) async throws -> [String] {
        MockData.myTeams
    }

    func updatePeople(iid: Int, role: PullRequestPersonRole, add: [String], remove: [String], repository: CodeHost) async throws {
        try? await Task.sleep(for: .milliseconds(300))
    }

    func resolveThread(id: String, repository: CodeHost) async throws {
        try? await Task.sleep(for: .milliseconds(300))
    }

    func reply(threadID: String, body: String, iid: Int, repository: CodeHost) async throws {
        try? await Task.sleep(for: .milliseconds(300))
    }

    func comment(iid: Int, body: String, repository: CodeHost) async throws {
        try? await Task.sleep(for: .milliseconds(300))
    }

    func requestChanges(iid: Int, body: String, repository: CodeHost) async throws {
        try? await Task.sleep(for: .milliseconds(300))
    }

    func addLineComment(iid: Int, comment: PullRequestLineComment, repository: CodeHost) async throws {
        try? await Task.sleep(for: .milliseconds(300))
    }

    func jobLog(jobID: String, repository: CodeHost) async throws -> String {
        try? await Task.sleep(for: .milliseconds(300))
        return "Test Suite 'All tests' started\nLoginTests.testWrongPassword failed: expected 401\n** TEST FAILED **"
    }

    func retryJob(jobID: String, repository: CodeHost) async throws {
        try? await Task.sleep(for: .milliseconds(300))
    }

    func fileContent(path: String, ref: String, repository: CodeHost) async throws -> String {
        try? await Task.sleep(for: .milliseconds(300))
        return (1...40).map { "line \($0) of \(path)" }.joined(separator: "\n")
    }

    func inbox(repository: CodeHost) async throws -> [InboxItem] {
        try? await Task.sleep(for: .milliseconds(300))
        return MockData.inboxItems
    }

    func markInboxDone(id: String, repository: CodeHost) async throws {
        try? await Task.sleep(for: .milliseconds(300))
    }

    func access(repository: CodeHost) async throws -> CodeHostAccess {
        CodeHostAccess(login: "alex", scopes: repository.kind == .github ? ["repo", "read:org"] : ["api"])
    }

    func accountEmails(repository: CodeHost) async throws -> [String] {
        [MockData.myEmail]
    }

    func setSubscribed(_ subscribed: Bool, requests: [PullRequestSummary], repository: CodeHost) async throws {
        try? await Task.sleep(for: .milliseconds(300))
    }
}
