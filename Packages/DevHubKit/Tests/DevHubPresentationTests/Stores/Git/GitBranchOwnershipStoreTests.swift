import Foundation
import Testing
import DevHubDomain
import DevHubTestSupport
@testable import DevHubMocks
@testable import DevHubPresentation

@Suite struct GitBranchOwnershipStoreTests {
    private let harness = StoreHarness(projects: [ProjectSample.app, ProjectSample.other])

    private var store: GitBranchOwnershipStore {
        harness.branchOwnership
    }

    private static let mine = GitBranchTip(hash: "a1", email: "alex@example.com")
    private static let mixed = GitBranchTip(hash: "b2", email: "alex@example.com")
    private static let theirs = GitBranchTip(hash: "c3", email: "sam@example.com")

    private func script() {
        harness.spies.git.userEmailResult = "Alex@Example.com"
        harness.spies.git.branchAuthorsResult = .success([
            "a1": [BranchAuthorCommit(email: "alex@example.com", isMerge: false)],
            "b2": [BranchAuthorCommit(email: "alex@example.com", isMerge: false), BranchAuthorCommit(email: "sam@example.com", isMerge: false)],
        ])
    }

    private var authorCalls: [SpyGitRepository.Call] {
        harness.spies.git.calls.filter {
            guard case .branchAuthors = $0 else { return false }
            return true
        }
    }

    @Test func everyBranchIsCheckingBeforeTheEmailsAreRead() {
        #expect(store.ownership(of: Self.mine) == .checking)
        #expect(store.ownership(of: Self.theirs) == .checking)
    }

    @Test func checkReadsOnlyTheBranchesWhoseTipIsMine() async {
        script()

        await store.check([Self.mine, Self.mixed, Self.theirs])

        #expect(authorCalls == [.branchAuthors(tips: ["a1", "b2"], base: store.baseRef, path: harness.workContext.checkoutPath)])
        #expect(store.ownership(of: Self.mine) == .mine)
        #expect(store.ownership(of: Self.mixed) == .notMine)
        #expect(store.ownership(of: Self.theirs) == .notMine)
        #expect(store.ownership(of: nil) == .notMine)
        #expect(store.isChecking == false)
    }

    @Test func theResultIsKeptUntilTheTipMoves() async {
        script()
        await store.check([Self.mine])

        await store.check([Self.mine])
        await store.check([Self.mine, GitBranchTip(hash: "a9", email: "alex@example.com")])

        #expect(authorCalls == [
            .branchAuthors(tips: ["a1"], base: store.baseRef, path: harness.workContext.checkoutPath),
            .branchAuthors(tips: ["a9"], base: store.baseRef, path: harness.workContext.checkoutPath),
        ])
    }

    @Test func theEmailsOfTheCodeHostAccountCount() async {
        harness.spies.git.webURLResult = CodeHost.gitHubSample.webURL
        harness.spies.codeHost.accountEmailsResult = .success(["42+alex@users.noreply.github.com"])

        await store.check([])

        #expect(store.emails == ["42+alex@users.noreply.github.com"])
        #expect(harness.spies.codeHost.calls.contains(.accountEmails(repository: .gitHubSample)))
    }

    @Test func aFailedHostReadIsLoggedAndTheLocalEmailStays() async {
        harness.spies.git.webURLResult = CodeHost.gitHubSample.webURL
        harness.spies.git.userEmailResult = "alex@example.com"
        harness.spies.codeHost.accountEmailsResult = .failure(TestError.scripted("not logged in"))

        await store.check([])

        #expect(store.emails == ["alex@example.com"])
        #expect(harness.activity.events.contains { $0.outcome == .failure })
    }

    @Test func aFailedAuthorReadIsLoggedAndTheBranchStaysChecking() async {
        script()
        harness.spies.git.branchAuthorsResult = .failure(TestError.scripted("bad base"))

        await store.check([Self.mine])

        #expect(store.ownership(of: Self.mine) == .checking)
        #expect(harness.activity.events.contains { $0.outcome == .failure })
    }

    @Test func theScopeIsSavedPerProject() {
        store.scope = .mine

        harness.session.selectedProjectID = ProjectSample.other.id
        #expect(store.scope == .all)

        harness.session.selectedProjectID = ProjectSample.app.id
        #expect(store.scope == .mine)
    }
}
