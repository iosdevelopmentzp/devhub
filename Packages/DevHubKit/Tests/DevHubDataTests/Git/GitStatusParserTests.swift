import DevHubDomain
import Testing
@testable import DevHubData

@Suite struct GitStatusParserTests {
    private let changes = GitStatusParser.parse(GitStatusFixture.porcelain)

    @Test func parsesEveryRecordInOrder() {
        #expect(changes == [
            GitFileChange(path: "staged.swift", originalPath: nil, area: .staged, kind: .modified),
            GitFileChange(path: "unstaged.swift", originalPath: nil, area: .unstaged, kind: .modified),
            GitFileChange(path: "both.swift", originalPath: nil, area: .staged, kind: .modified),
            GitFileChange(path: "both.swift", originalPath: nil, area: .unstaged, kind: .modified),
            GitFileChange(path: "added.swift", originalPath: nil, area: .staged, kind: .added),
            GitFileChange(path: "removed.swift", originalPath: nil, area: .unstaged, kind: .deleted),
            GitFileChange(path: "renamed.swift", originalPath: "old name.swift", area: .staged, kind: .renamed),
            GitFileChange(path: "copy.swift", originalPath: "source.swift", area: .staged, kind: .copied),
            GitFileChange(path: "moved.swift", originalPath: "origin.swift", area: .staged, kind: .renamed),
            GitFileChange(path: "moved.swift", originalPath: nil, area: .unstaged, kind: .modified),
            GitFileChange(path: "type.swift", originalPath: nil, area: .staged, kind: .typeChanged),
            GitFileChange(path: "weird.swift", originalPath: nil, area: .staged, kind: .other("X")),
            GitFileChange(path: "new folder/file.txt", originalPath: nil, area: .untracked, kind: .untracked),
            GitFileChange(path: "conflict.swift", originalPath: nil, area: .conflicted, kind: .conflicted),
            GitFileChange(path: "both-added.swift", originalPath: nil, area: .conflicted, kind: .conflicted),
            GitFileChange(path: "both-deleted.swift", originalPath: nil, area: .conflicted, kind: .conflicted),
            GitFileChange(path: "added-by-us.swift", originalPath: nil, area: .conflicted, kind: .conflicted),
            GitFileChange(path: "deleted-by-them.swift", originalPath: nil, area: .conflicted, kind: .conflicted),
        ])
    }

    @Test func emptyOutputHasNoChanges() {
        #expect(GitStatusParser.parse("").isEmpty)
    }

    @Test func skipsRecordsTooShortToHoldAPath() {
        #expect(GitStatusParser.parse("M \0?? a\0") == [
            GitFileChange(path: "a", originalPath: nil, area: .untracked, kind: .untracked),
        ])
    }

    // MARK: Checkout status

    @Test func readsTheBranchUpstreamAndDistance() {
        let status = GitStatusParser.checkout(GitStatusFixture.branchV2)

        #expect(status.branch == "feature/ABC-1")
        #expect(status.local.head == "012345678")
        #expect(status.local.upstream == "origin/feature/ABC-1")
        #expect(status.local.isUpstreamGone == false)
        #expect(status.local.ahead == 2)
        #expect(status.local.behind == 3)
    }

    @Test func countsChangedRenamedConflictedAndUntrackedFilesOncePerPath() {
        #expect(GitStatusParser.checkout(GitStatusFixture.branchV2).local.changedFiles == 6)
    }

    @Test func aBranchInSyncHasNoDistanceAndNoChanges() {
        let status = GitStatusParser.checkout(GitStatusFixture.inSyncV2)

        #expect(status.branch == "main")
        #expect(status.local.ahead == 0)
        #expect(status.local.behind == 0)
        #expect(status.local.changedFiles == 0)
        #expect(status.local.isUpstreamGone == false)
    }

    @Test func aDetachedHeadHasNoBranch() {
        let status = GitStatusParser.checkout(GitStatusFixture.detachedHeaderV2)

        #expect(status.branch == nil)
        #expect(status.local.head == "fedcba987")
        #expect(status.local.upstream == nil)
        #expect(status.local.changedFiles == 0)
    }

    @Test func aBranchWithoutAnUpstreamIsNotGone() {
        let status = GitStatusParser.checkout(GitStatusFixture.noUpstreamV2)

        #expect(status.branch == "topic/local")
        #expect(status.local.upstream == nil)
        #expect(status.local.isUpstreamGone == false)
        #expect(status.local.changedFiles == 1)
    }

    @Test func anUpstreamWithoutCountsIsGone() {
        let status = GitStatusParser.checkout(GitStatusFixture.goneUpstreamV2)

        #expect(status.local.upstream == "origin/feature/old")
        #expect(status.local.isUpstreamGone)
        #expect(status.local.ahead == 0)
        #expect(status.local.behind == 0)
    }

    @Test func aRepositoryWithoutCommitsHasNoHead() {
        let status = GitStatusParser.checkout(GitStatusFixture.initialV2)

        #expect(status.branch == "main")
        #expect(status.local.head == "")
    }

    @Test func emptyOutputIsAnEmptyStatus() {
        let status = GitStatusParser.checkout("")

        #expect(status.branch == nil)
        #expect(status.local.changedFiles == 0)
        #expect(status.local.aheadOfBase == nil)
        #expect(status.local.operation == nil)
    }
}
