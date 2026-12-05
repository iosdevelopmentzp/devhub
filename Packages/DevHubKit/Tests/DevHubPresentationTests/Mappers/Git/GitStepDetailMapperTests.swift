import DevHubDomain
import DevHubUI
import Foundation
import Testing
@testable import DevHubPresentation

@Suite struct GitStepDetailMapperTests {
    private func detail(_ step: String, _ snapshot: GitSnapshot = GitSnapshotFixture.clean, host: Bool = true, circleCI: Bool = false) -> GitStepDetailModel.Content {
        GitStepDetailMapper.detail(for: step, snapshot: snapshot, hasCodeHost: host, hasCircleCI: circleCI, words: .gitLab).content
    }

    private func actions(_ content: GitStepDetailModel.Content) -> [GitStepAction] {
        guard case .actions(_, let actions) = content else { return [] }
        return actions.map(\.id)
    }

    @Test func changesOfferShowAndStashWhenTheTreeIsDirty() {
        var snapshot = GitSnapshotFixture.clean
        snapshot.changedFiles = 3

        #expect(detail("changes", snapshot) == .actions(text: "3 changed files", [
            GitStepActionModel(id: .showChanges, title: "Show Changes", systemImage: "list.bullet", hint: "Open the Changes section: stage files and commit", isDisabled: false),
            GitStepActionModel(id: .stash, title: "Stash…", systemImage: "tray.and.arrow.down", hint: "Put away all local changes, untracked files too. git stash push --include-untracked", isDisabled: false),
        ]))
    }

    @Test func aCleanTreeOrAnOperationOffersOnlyShowChanges() {
        var snapshot = GitSnapshotFixture.clean
        #expect(actions(detail("changes", snapshot)) == [.showChanges])

        snapshot.changedFiles = 2
        snapshot.operation = "rebase"
        #expect(actions(detail("changes", snapshot)) == [.showChanges])
    }

    @Test(arguments: [
        (1, 0, false, true),
        (0, 2, true, false),
        (0, 0, true, true),
    ])
    func pushAndPullAreEnabledByTheDistanceToTheUpstream(ahead: Int, behind: Int, pushDisabled: Bool, pullDisabled: Bool) {
        var snapshot = GitSnapshotFixture.clean
        snapshot.ahead = ahead
        snapshot.behind = behind

        guard case .actions(_, let actions) = detail("push", snapshot) else {
            Issue.record("push gives actions")
            return
        }
        #expect(actions.map(\.id) == [.push, .pull])
        #expect(actions.map(\.isDisabled) == [pushDisabled, pullDisabled])
    }

    @Test func anUnpushedBranchCanPublish() {
        var snapshot = GitSnapshotFixture.clean
        snapshot.upstream = nil

        guard case .actions(let text, let actions) = detail("push", snapshot) else {
            Issue.record("push gives actions")
            return
        }
        #expect(text == "Not pushed yet. Push creates the remote branch.")
        #expect(actions.map(\.isDisabled) == [false, true])
    }

    @Test(arguments: ["request", "review", "merge"])
    func theRequestStepsShowTheRequestLine(step: String) {
        #expect(detail(step) == .request)
    }

    @Test func checksShowCircleCIWhenItIsThereElseTheRequestLine() {
        #expect(detail("checks", circleCI: true) == .checks)
        #expect(detail("checks") == .request)
    }

    @Test func withoutACodeHostTheRequestStepsExplain() {
        #expect(detail("request", host: false) == .note("The remote of this checkout is not on GitHub or GitLab"))
        #expect(detail("checks", host: false) == .note("The remote of this checkout is not on GitHub or GitLab"))
    }
}
