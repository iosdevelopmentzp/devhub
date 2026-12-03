import DevHubDomain
import DevHubTestSupport
import Foundation
import Testing
@testable import DevHubData

@Suite struct GhPullRequestRepositoryTests {
    @Test func peopleArgumentsAddAndRemoveByRole() {
        #expect(GhPullRequestRepository.peopleArguments(iid: 12, role: .reviewer, add: ["sam", "kim"], remove: ["lee"]) == ["edit", "12", "--add-reviewer", "sam,kim", "--remove-reviewer", "lee"])
        #expect(GhPullRequestRepository.peopleArguments(iid: 12, role: .assignee, add: [], remove: ["alex"]) == ["edit", "12", "--remove-assignee", "alex"])
    }

    @Test func listSearchesTheRepositoryAndPassesTheCursor() {
        let variables = GhPullRequestRepository.listVariables(PullRequestQuery(scope: .mine, state: .merged, pageSize: 30), after: "abc", repository: .gitHubSample)

        #expect(variables.map { "\($0.name)=\($0.value)" } == [
            "search=repo:example/app is:pr author:@me is:merged sort:updated-desc",
            "owner=example",
            "name=app",
            "after=abc",
        ])
    }

    @Test func theFirstPageHasNoCursor() {
        let variables = GhPullRequestRepository.listVariables(PullRequestQuery(scope: .all, state: .opened, pageSize: 30), after: nil, repository: .gitHubSample)

        #expect(variables.contains { $0.name == "after" } == false)
    }

    @Test func mergeChoosesTheMethodAndTheBranchDeletion() {
        #expect(GhPullRequestRepository.mergeArguments(iid: 7, squash: true, removeSourceBranch: true) == ["merge", "7", "--squash", "--delete-branch"])
        #expect(GhPullRequestRepository.mergeArguments(iid: 7, squash: false, removeSourceBranch: false) == ["merge", "7", "--merge"])
    }

    @Test func createSendsTheDraftAsABoolean() {
        let request = NewPullRequest(sourceBranch: "feature/ABC-9", targetBranch: "main", title: "@sam ABC-9", description: "Ticket: ABC-9", labels: [], isDraft: true, removeSourceBranch: false, squash: false)

        let fields = GhPullRequestRepository.createFields(request).flatMap(\.arguments)

        #expect(fields == ["-f", "head=feature/ABC-9", "-f", "base=main", "-f", "title=@sam ABC-9", "-f", "body=Ticket: ABC-9", "-F", "draft=true"])
    }

    @Test func commentAndRequestChangesUseTheBodyFlag() {
        #expect(GhPullRequestRepository.commentArguments(iid: 7, body: "Looks good") == ["comment", "7", "--body", "Looks good"])
        #expect(GhPullRequestRepository.requestChangesArguments(iid: 7, body: "Fix the test") == ["review", "7", "--request-changes", "--body", "Fix the test"])
    }

    @Test func aLineCommentNamesTheSideOfTheLine() throws {
        let added = PullRequestLineComment(path: "App/a.swift", oldPath: "Old/a.swift", newLine: 12, oldLine: nil, body: "Why?", headSHA: "abc")
        let removed = PullRequestLineComment(path: "App/a.swift", oldPath: "Old/a.swift", newLine: nil, oldLine: 9, body: "Why?", headSHA: "abc")

        #expect(try GhPullRequestRepository.lineCommentFields(added).flatMap(\.arguments) == ["-f", "body=Why?", "-f", "commit_id=abc", "-f", "path=App/a.swift", "-F", "line=12", "-f", "side=RIGHT"])
        #expect(try GhPullRequestRepository.lineCommentFields(removed).flatMap(\.arguments) == ["-f", "body=Why?", "-f", "commit_id=abc", "-f", "path=Old/a.swift", "-F", "line=9", "-f", "side=LEFT"])
    }

    @Test func aLineCommentNeedsTheHeadCommit() {
        let comment = PullRequestLineComment(path: "a.swift", oldPath: "a.swift", newLine: 1, oldLine: nil, body: "x", headSHA: nil)

        #expect(throws: PullRequestError.self) {
            try GhPullRequestRepository.lineCommentFields(comment)
        }
    }

    @Test func aFileIsReadFromTheContentsEndpointAtTheRef() {
        #expect(GhPullRequestRepository.fileContentEndpoint(path: "App/Login View.swift", ref: "abc123", repository: .gitHubSample) == "repos/example/app/contents/App/Login%20View.swift?ref=abc123")
        #expect(GhPullRequestRepository.fileContentEndpoint(path: "a.swift", ref: "feature/login", repository: .gitHubSample) == "repos/example/app/contents/a.swift?ref=feature/login")
    }

    @Test func subscriptionVariablesNameEachIDAndTheState() {
        #expect(GhPullRequestRepository.subscriptionVariables(["PR_a", "PR_b"], subscribed: false).map { "\($0.name)=\($0.value)" } == ["id0=PR_a", "id1=PR_b", "state=UNSUBSCRIBED"])
        #expect(GhPullRequestRepository.subscriptionVariables(["PR_a"], subscribed: true).map { "\($0.name)=\($0.value)" } == ["id0=PR_a", "state=SUBSCRIBED"])
    }

    @Test func subscriptionsGoInChunksOfTwenty() {
        let ids = (1...45).map { "PR_\($0)" }

        let chunks = GhPullRequestRepository.subscriptionChunks(ids)

        #expect(chunks.map(\.count) == [20, 20, 5])
        #expect(chunks.flatMap { $0 } == ids)
        #expect(GhPullRequestRepository.subscriptionChunks([]).isEmpty)
    }
}
