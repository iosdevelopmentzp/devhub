import Foundation
import Testing
import DevHubDomain
@testable import DevHubPresentation

@Suite struct GitMineBranchesMapperTests {
    private static func local(_ name: String, tip: String?, changed: Double, visited: Double? = nil) -> GitBranch {
        GitBranch(
            name: name,
            upstream: nil,
            ahead: 0,
            behind: 0,
            isGone: false,
            isMerged: false,
            subject: "",
            commitDate: Date(timeIntervalSince1970: changed),
            lastVisited: visited.map { Date(timeIntervalSince1970: $0) },
            worktreePath: nil,
            tipHash: tip,
            authorEmail: "alex@example.com"
        )
    }

    private static let branches = [
        local("b-old", tip: "1", changed: 100, visited: 900),
        local("a-new", tip: "2", changed: 300),
        local("c-theirs", tip: "3", changed: 500),
        local("d-checking", tip: "4", changed: 200),
        local("e-no-tip", tip: nil, changed: 400),
    ]

    private static func ownership(_ tip: GitBranchTip?) -> GitBranchOwnership {
        switch tip?.hash {
        case "1", "2": .mine
        case "4": .checking
        default: .notMine
        }
    }

    @Test func hidesBranchesThatAreNotMineAndKeepsTheCheckingOnes() {
        let entries = GitMineBranchesMapper.locals(Self.branches, sort: .lastChange, ownership: Self.ownership)

        #expect(entries.map(\.branch.name) == ["a-new", "d-checking", "b-old"])
        #expect(entries.map(\.isChecking) == [false, true, false])
    }

    @Test(arguments: [
        (GitBranchSort.lastChange, ["a-new", "d-checking", "b-old"]),
        (.lastVisit, ["b-old", "a-new", "d-checking"]),
        (.name, ["a-new", "b-old", "d-checking"]),
    ])
    func sortsByTheChosenOrder(sort: GitBranchSort, expected: [String]) {
        #expect(GitMineBranchesMapper.locals(Self.branches, sort: sort, ownership: Self.ownership).map(\.branch.name) == expected)
    }

    @Test func remotesSortByTheLastChangeWhenTheVisitIsAsked() {
        let remotes = [
            RemoteBranch(name: "origin/old", author: "Alex", subject: "", commitDate: Date(timeIntervalSince1970: 100), tipHash: "1", authorEmail: nil),
            RemoteBranch(name: "origin/new", author: "Alex", subject: "", commitDate: Date(timeIntervalSince1970: 300), tipHash: "2", authorEmail: nil),
        ]

        #expect(GitMineBranchesMapper.remotes(remotes, sort: .lastVisit, ownership: Self.ownership).map(\.branch.name) == ["origin/new", "origin/old"])
    }

    @Test func tipsComeFromBranchesWithAHash() {
        #expect(GitMineBranchesMapper.tips(locals: Self.branches, remotes: []).map(\.hash) == ["1", "2", "3", "4"])
    }

    @Test func remoteBranchesHaveNoVisitOrder() {
        #expect(GitBranchSort.options(isRemote: true) == [.lastChange, .name])
        #expect(GitBranchSort.options(isRemote: false) == [.lastChange, .lastVisit, .name])
    }
}
