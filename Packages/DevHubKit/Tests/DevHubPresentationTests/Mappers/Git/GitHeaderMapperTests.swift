import DevHubDomain
import DevHubUI
import Foundation
import Testing
import DevHubTestSupport
@testable import DevHubPresentation

@Suite struct GitHeaderMapperTests {
    private func model(
        _ snapshot: GitSnapshot = GitSnapshotFixture.clean,
        ticket: TicketSettings = .standard,
        conflicts: [String] = [],
        pills: [ConfigActionItemModel] = []
    ) -> GitHeaderModel {
        GitHeaderMapper.model(for: snapshot, baseName: "dev", ticket: ticket, words: .gitLab, checkoutPath: "/repo", conflictedFiles: conflicts, pills: pills)
    }

    @Test func cleanTrackedBranch() {
        let model = model()

        #expect(model.branchTitle == "feature/login")
        #expect(model.branchCopyValue == "feature/login")
        #expect(model.head == "a1b2c3d")
        #expect(model.operationText == nil)
        #expect(model.canContinueOperation == false)
        #expect(model.webBranch == "feature/login")
        #expect(model.newPullRequestHint == "New merge request for feature/login: title, description and labels here, pushes first when needed")
        #expect(model.branchOnWebHint == "Open feature/login in GitLab")
        #expect(model.forcePushMessage == "Force push feature/login? The remote branch is replaced with your local one. --force-with-lease refuses when someone else pushed meanwhile.")
        #expect(model.rebaseMessage == "Rebase feature/login on origin/dev? 0 new commits come in. Local changes are stashed and restored. After that you need a force push.")
    }

    // MARK: Facts line

    @Test func theFactsLineHasTheUpstreamAndTheDistanceToTheBase() {
        let model = model()

        #expect(model.upstreamFact == TagModel("origin/feature/login", systemImage: "icloud", hint: "The remote branch of this branch. Click to copy."))
        #expect(model.baseFact == TagModel("even with origin/dev", systemImage: "arrow.triangle.branch", hint: "This branch has the same commits as origin/dev"))
        #expect(model.stashFact == nil)
        #expect(model.ticket == nil)
        #expect(model.hasFacts)
    }

    @Test(arguments: [
        (12, 4, "12 behind · 4 ahead of origin/dev"),
        (12, 0, "12 behind origin/dev"),
        (0, 4, "4 ahead of origin/dev"),
    ])
    func theBaseFactNamesBothSides(behind: Int, ahead: Int, expected: String) {
        var snapshot = GitSnapshotFixture.clean
        snapshot.behindBase = behind
        snapshot.aheadOfBase = ahead

        #expect(model(snapshot).baseFact?.text == expected)
    }

    @Test func theStashFactCountsTheEntries() {
        var snapshot = GitSnapshotFixture.clean
        snapshot.stashCount = 2

        #expect(model(snapshot).stashFact == TagModel("2 stashed", systemImage: "tray.full", hint: "2 entries in git stash, shared by all worktrees. Click to see them."))
    }

    @Test func theBranchTicketIsInTheFactsLine() {
        var snapshot = GitSnapshotFixture.clean
        snapshot.branch = "feature/ABC-12-login"

        let model = model(snapshot, ticket: .linking("https://t.example.com/{key}"))

        #expect(model.ticket?.key == "ABC-12")
        #expect(model.ticket?.url == URL(string: "https://t.example.com/ABC-12"))
    }

    @Test func detachedHeadHasNoUpstreamAndNoBaseFact() {
        var snapshot = GitSnapshotFixture.clean
        snapshot.branch = nil
        snapshot.upstream = nil

        let model = model(snapshot)

        #expect(model.branchTitle == "detached HEAD")
        #expect(model.branchCopyValue == "a1b2c3d")
        #expect(model.upstreamFact == nil)
        #expect(model.baseFact == nil)
        #expect(model.hasFacts == false)
        #expect(model.webBranch == nil)
        #expect(disabled(model) == [.pull, .push, .rebase, .forcePush])
    }

    @Test func withoutWebURLThereIsNoRequestButton() {
        var snapshot = GitSnapshotFixture.clean
        snapshot.webURL = nil

        #expect(model(snapshot).webBranch == nil)
    }

    // MARK: Actions

    @Test func fetchPullPushAndRebaseHaveALabelAndTheRestIsInMore() {
        let model = model()

        #expect(model.primaryActions.map(\.id) == [.fetch, .pull, .push, .rebase])
        #expect(model.primaryActions.map(\.title) == ["Fetch", "Pull", "Push", "Rebase on dev…"])
        #expect(model.moreActions.map(\.id) == [.forcePush, .updateBase])
        #expect(model.moreActions.map(\.title) == ["Force Push…", "Update dev"])
        #expect(disabled(model).isEmpty)
        #expect(action(.fetch, in: model)?.hint == "Download new commits and branches from the remote. git fetch --prune <remote>")
        #expect(action(.pull, in: model)?.hint == "Fast-forward this branch from its remote. git pull --ff-only")
        #expect(action(.push, in: model)?.hint == "Send your commits. git push")
        #expect(action(.forcePush, in: model)?.hint == "Replace the remote branch with yours. Asks first. git push --force-with-lease")
        #expect(action(.rebase, in: model)?.hint == "Fetch dev and replay your commits on top of it. Asks first. git rebase --autostash origin/dev")
        #expect(action(.updateBase, in: model)?.hint == "Fast-forward the local dev branch without switching to it")
    }

    @Test func thePillsStayInTheRow() {
        #expect(model(pills: [.preview]).pills == [.preview])
        #expect(model().pills.isEmpty)
    }

    @Test func changesPutStashIntoMore() {
        var snapshot = GitSnapshotFixture.clean
        snapshot.changedFiles = 1
        snapshot.stashCount = 3

        #expect(model(snapshot).moreActions.last == GitHeaderActionModel(
            id: .stash,
            title: "Stash…",
            systemImage: "tray.and.arrow.down",
            hint: "Put away all local changes, untracked files too, with an optional message. git stash push --include-untracked",
            isDisabled: false
        ))
    }

    @Test func aCleanTreeWithAStashPutsPopStashIntoMore() {
        var snapshot = GitSnapshotFixture.clean
        snapshot.stashCount = 1

        #expect(model(snapshot).moreActions.last == GitHeaderActionModel(
            id: .popStash,
            title: "Pop Stash",
            systemImage: "tray.and.arrow.up",
            hint: "Bring back the newest stash. git stash pop",
            isDisabled: false
        ))
    }

    @Test func aBranchWithoutUpstreamPublishes() {
        var snapshot = GitSnapshotFixture.clean
        snapshot.upstream = nil

        let model = model(snapshot)

        #expect(action(.push, in: model)?.hint == "Publish this branch. git push -u <remote> <branch>")
        #expect(action(.pull, in: model)?.isDisabled == true)
    }

    // MARK: Operation and AI launch

    @Test func rebaseInProgress() {
        var snapshot = GitSnapshotFixture.clean
        snapshot.operation = "rebase"

        let model = model(snapshot)

        #expect(model.operationText == "Rebase in progress. Resolve conflicts in the terminal or Xcode, then continue.")
        #expect(model.canContinueOperation)
        #expect(disabled(model) == [.rebase])
    }

    @Test func mergeInProgressCannotContinueFromDevHub() {
        var snapshot = GitSnapshotFixture.clean
        snapshot.operation = "merge"

        let model = model(snapshot)

        #expect(model.operationText == "Merge in progress. Resolve conflicts in the terminal or Xcode, then continue.")
        #expect(model.canContinueOperation == false)
    }

    @Test(arguments: ["rebase", "merge"])
    func anOperationWithConflictsOffersTheAILaunch(operation: String) throws {
        var snapshot = GitSnapshotFixture.clean
        snapshot.operation = operation

        let launch = try #require(model(snapshot, conflicts: ["App/A.swift", "App/B.swift"]).conflictsLaunch)

        #expect(launch.touchpoint == .conflicts)
        #expect(launch.count == 2)
        #expect(launch.subject == "feature/login")
        #expect(launch.checkout == .path("/repo"))
        #expect(launch.facts == .text("Files with conflicts:\n- App/A.swift\n- App/B.swift"))
        #expect(launch.values == ["operation": operation, "branch": "feature/login", "base_branch": "origin/dev", "checkout_path": "/repo"])
    }

    @Test func anOperationWithoutConflictsHasNoAILaunch() {
        var snapshot = GitSnapshotFixture.clean
        snapshot.operation = "rebase"

        #expect(model(snapshot).conflictsLaunch == nil)
    }

    @Test func noOperationHasNoAILaunch() {
        #expect(model(conflicts: ["App/A.swift"]).conflictsLaunch == nil)
    }

    @Test func fetchedText() {
        #expect(GitHeaderMapper.fetchedText(Date(timeIntervalSinceNow: -60)).hasPrefix("fetched "))
    }

    private func action(_ id: GitHeaderAction, in model: GitHeaderModel) -> GitHeaderActionModel? {
        model.actions.first { $0.id == id }
    }

    private func disabled(_ model: GitHeaderModel) -> [GitHeaderAction] {
        model.actions.filter(\.isDisabled).map(\.id)
    }
}
