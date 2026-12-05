import Foundation
import DevHubDomain

struct MockGitRepository: GitRepository {

    func webURL(checkoutPath: String, remote: String) async -> URL? {
        URL(string: "https://gitlab.com/example/app")
    }

    func state(checkoutPath: String, mainPath: String, settings: GitSettings) async throws -> GitRepositoryState {
        let now = Date()
        return GitRepositoryState(
            snapshot: GitSnapshot(
                branch: "feature/ABC-2324-paid-call",
                head: "0362516c7",
                upstream: "origin/feature/ABC-2324-paid-call",
                ahead: 1,
                behind: 0,
                changedFiles: 4,
                stashCount: 1,
                operation: nil,
                baseBranch: "origin/dev",
                aheadOfBase: 4,
                behindBase: 12,
                lastFetch: now.addingTimeInterval(-1_800),
                webURL: URL(string: "https://gitlab.com/example/app")
            ),
            localBranches: [
                GitBranch(name: "feature/ABC-2324-paid-call", upstream: "origin/feature/ABC-2324-paid-call", ahead: 1, behind: 0, isGone: false, isMerged: false, subject: "ABC-2324: Add the payment sheet before a call", commitDate: now.addingTimeInterval(-7_200), lastVisited: now.addingTimeInterval(-600), worktreePath: mainPath, author: "Alex", tipHash: "0362516c73ac02ae16961be5dce11137392a397a", authorEmail: MockData.myEmail),
                GitBranch(name: "feature/ABC-2401-gifts", upstream: "origin/feature/ABC-2401-gifts", ahead: 0, behind: 0, isGone: false, isMerged: false, subject: "ABC-2401: Gift animation", commitDate: now.addingTimeInterval(-90_000), lastVisited: now.addingTimeInterval(-172_000), worktreePath: nil, author: "Alex", tipHash: "7d7d7d7d7d7d7d7d7d7d7d7d7d7d7d7d7d7d7d7d", authorEmail: MockData.myEmail),
                GitBranch(name: "dev", upstream: "origin/dev", ahead: 0, behind: 12, isGone: false, isMerged: true, subject: "Merge branch 'ABC-1881' into 'dev'", commitDate: now.addingTimeInterval(-3_600), lastVisited: now.addingTimeInterval(-86_400), worktreePath: nil, author: "GitLab", tipHash: "cf17ab4f1aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa", authorEmail: "gitlab@example.com"),
                GitBranch(name: "ABC-2245-leaderboarLocalizationFixes", upstream: "origin/ABC-2245-leaderboarLocalizationFixes", ahead: 0, behind: 0, isGone: true, isMerged: true, subject: "Rename the Leaderboard diamonds keys", commitDate: now.addingTimeInterval(-172_800), lastVisited: now.addingTimeInterval(-259_200), worktreePath: "\(mainPath)/.worktrees/ABC-2245", author: "Sam", tipHash: "8f8f8f8f8f8f8f8f8f8f8f8f8f8f8f8f8f8f8f8f", authorEmail: MockData.otherEmail)
            ],
            remoteBranches: [
                RemoteBranch(name: "origin/dev", author: "GitLab", subject: "Merge branch 'ABC-1881' into 'dev'", commitDate: now.addingTimeInterval(-3_600), tipHash: "cf17ab4f1aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa", authorEmail: "gitlab@example.com"),
                RemoteBranch(name: "origin/feature/ABC-2324-paid-call", author: "Alex", subject: "ABC-2324: Add the payment sheet before a call", commitDate: now.addingTimeInterval(-7_300), tipHash: "9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e", authorEmail: MockData.myEmail),
                RemoteBranch(name: "origin/ABC-2510-newOnboarding", author: "Sam", subject: "Onboarding step 2", commitDate: now.addingTimeInterval(-20_000), tipHash: "6c6c6c6c6c6c6c6c6c6c6c6c6c6c6c6c6c6c6c6c", authorEmail: MockData.otherEmail)
            ],
            history: [
                GitCommit(hash: "0362516c73ac02ae16961be5dce11137392a397a", shortHash: "0362516c7", author: "Alex", date: now.addingTimeInterval(-7_200), subject: "ABC-2324: Add the payment sheet before a call", isPushed: false, refs: [GitCommitRef(kind: .head, name: "HEAD"), GitCommitRef(kind: .localBranch, name: "feature/ABC-2324-paid-call")]),
                GitCommit(hash: "cf17ab4f1aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa", shortHash: "cf17ab4f1", author: "GitLab", date: now.addingTimeInterval(-90_000), subject: "Merge branch 'ABC-1881-neverCarriedSettled' into 'dev'", isPushed: true, refs: [GitCommitRef(kind: .remoteBranch, name: "origin/dev"), GitCommitRef(kind: .tag, name: "v4.12")], isMerge: true)
            ],
            stashes: [
                GitStash(index: 0, hash: "5a5a5a5a5a5a5a5a5a5a5a5a5a5a5a5a5a5a5a5a", branch: "feature/ABC-2324-paid-call", message: "half done: payment retry", date: now.addingTimeInterval(-3_600))
            ]
        )
    }

    func commitSubjects(from base: String, to head: String, in path: String) async throws -> [String] {
        ["ABC-2324: Add the payment sheet", "ABC-2324: Retry a failed payment"]
    }

    func pullRequestTemplate(in path: String, file: String) async -> String? {
        nil
    }

    func userEmail(in path: String) async -> String? {
        MockData.myEmail
    }

    func branchAuthors(tips: [String], base: String, in path: String) async throws -> [String: [BranchAuthorCommit]] {
        try await Task.sleep(for: .milliseconds(400))
        return Dictionary(uniqueKeysWithValues: Set(tips).map { ($0, MockData.branchAuthors[$0] ?? []) })
    }

    func perform(_ command: GitCommand, in path: String) async throws {
        try await Task.sleep(for: .milliseconds(600))
    }
}
