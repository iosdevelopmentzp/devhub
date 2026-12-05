import DevHubDomain
import DevHubUI
import Foundation
import Testing
@testable import DevHubPresentation

@Suite struct GitSectionBarMapperTests {
    @Test func theTabsCarryTheirCounts() {
        let items = GitSectionBarMapper.items(GitSectionBarMapper.Counts(local: 3, remote: 2, changed: 4, hidden: 1, stashed: 2))

        #expect(items.map(\.id) == [.local, .remote, .history, .reflog, .changes, .hidden, .stash])
        #expect(items.map(\.title) == ["Local", "Remote", "History", "Reflog", "Changes", "Hidden", "Stash"])
        #expect(items.map(\.badge) == ["3", "2", nil, nil, "4", "1", "2"])
    }

    @Test func noStashHidesTheStashTabAndZeroShowsNoBadge() {
        let items = GitSectionBarMapper.items(GitSectionBarMapper.Counts(local: 0, remote: 0, changed: 0, hidden: 0, stashed: 0))

        #expect(items.map(\.id) == [.local, .remote, .history, .reflog, .changes, .hidden])
        #expect(items.allSatisfy { $0.badge == nil })
    }

    @Test(arguments: [
        (GitStore.Section.local, true),
        (.remote, true),
        (.history, false),
        (.changes, false),
        (.stash, false),
    ])
    func onlyBranchListsHaveTheMineScope(section: GitStore.Section, expected: Bool) {
        #expect(GitSectionBarMapper.hasBranchScope(section) == expected)
    }

    @Test func theHistoryHintFollowsTheScope() {
        #expect(GitSectionBarMapper.hint(for: .history, historyScope: .branch, baseName: "dev") == "Not in dev yet. Click a commit to see its files.")
        #expect(GitSectionBarMapper.hint(for: .history, historyScope: .all, baseName: "dev") == "Last 150 commits. Click a commit to see its files.")
    }

    @Test func theMineHintNamesTheEmailsOrAsksForOne() {
        #expect(GitSectionBarMapper.mineHint(baseRef: "origin/dev", emails: ["b@example.com", "a@example.com"], hasEmails: true).hasSuffix("Your emails: a@example.com, b@example.com."))
        #expect(GitSectionBarMapper.mineHint(baseRef: "origin/dev", emails: [], hasEmails: true).contains("git config user.email"))
        #expect(GitSectionBarMapper.mineHint(baseRef: "origin/dev", emails: [], hasEmails: false) == "Mine: only the branches whose commits after origin/dev are all yours, newest change first.")
    }
}
