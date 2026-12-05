import DevHubDomain
import DevHubTestSupport
import DevHubUI
import Foundation
import Testing
@testable import DevHubPresentation

@Suite struct WorktreeRowMapperTests {
    let clean = TagModel("clean", tint: .green, systemImage: "checkmark")
    let merged = TagModel("merged into dev", tint: .purple, systemImage: "arrow.triangle.merge")
    let remoteDeleted = TagModel("remote branch deleted", tint: .purple, systemImage: "icloud.slash")
    let bootstrapTag = TagModel(
        "needs bootstrap",
        tint: .orange,
        systemImage: "wrench.and.screwdriver",
        hint: "Pods is missing in this worktree. Click to run scripts/bootstrap.sh."
    )

    @Test func mainCheckout() {
        let model = row(WorktreeFixture.main)

        #expect(model.id == WorktreeFixture.main.id)
        #expect(model.title == "dev")
        #expect(model.titleCopyValue == "dev")
        #expect(model.path == WorktreeFixture.mainPath)
        #expect(model.pathCopyLabel == WorktreeFixture.mainPath.abbreviatingHome)
        #expect(model.displayPath == WorktreeFixture.mainPath.abbreviatingHome)
        #expect(model.head == "a1b2c3d")
        #expect(model.branch == "dev")
        #expect(model.lastCommit == "Merge branch 'feature/login'")
        #expect(model.lastActivityText == nil)
        #expect(model.icon == "house.fill")
        #expect(model.iconHint == "Main checkout")
        #expect(model.iconTint == .indigo)
        #expect(model.status == clean)
        #expect(model.attentionTags.isEmpty)
        #expect(model.facts == [TagModel("main", tint: .indigo, hint: "The main checkout of the project")])
        #expect(model.commitLine == "Merge branch 'feature/login'")
        #expect(model.canDelete == false)
        #expect(model.buildAndRunTint == .green)
        #expect(model.deleteTint == .red)
        #expect(model.deleteTitle == "Delete worktree dev?")
        #expect(model.deleteBranchLabel == "Delete branch dev")
        #expect(model.derivedDataLabel == "No DerivedData found")
        #expect(model.canDeleteDerivedData == false)
    }

    @Test func linkedWorktreeInProgress() {
        let model = row(WorktreeFixture.linked)

        #expect(model.icon == "arrow.triangle.branch")
        #expect(model.iconHint == "Linked worktree")
        #expect(model.iconTint == .blue)
        #expect(model.status == clean)
        #expect(model.attentionTags.isEmpty)
        #expect(model.facts.isEmpty)
        #expect(model.lastActivityText?.isEmpty == false)
        #expect(model.commitLine?.hasSuffix(" · \(WorktreeFixture.linked.lastCommit)") == true)
        #expect(model.displayPath == "/Users/dev/Projects/ExampleApp-login".abbreviatingHome)
        #expect(model.canDelete)
        #expect(model.canOpen)
        #expect(model.canBuildAndRun)
        #expect(model.canUseAsBuildSource)
        #expect(model.deleteWarnings.isEmpty)
        #expect(model.defaultDeleteBranch == false)
    }

    @Test func aWorktreeInsideTheMainCheckoutShowsARelativePath() {
        let model = row(WorktreeFixture.nested)

        #expect(model.icon == "arrow.triangle.branch")
        #expect(model.iconHint == "Linked worktree")
        #expect(model.displayPath == ".worktrees/gifts")
        #expect(model.lastCommit == nil)
        #expect(model.commitLine == nil)
        #expect(model.facts.isEmpty)
    }

    @Test func withoutABootstrapScriptTheRowCannotRunOne() {
        let model = WorktreeRowMapper.model(
            for: WorktreeFixture.linked,
            baseBranch: "origin/dev",
            mainCheckoutPath: WorktreeFixture.mainPath,
            derivedDataSize: nil,
            isBusy: false,
            isBootstrapping: false,
            isActive: false,
            isBuildSource: false,
            buildIsRunning: false,
            git: .standard,
            configActions: []
        )

        #expect(model.canRunBootstrap == false)
    }

    @Test func dirtyWorktree() {
        var worktree = WorktreeFixture.linked
        worktree.changedFiles = 3

        let model = row(worktree)

        #expect(model.iconTint == .orange)
        #expect(model.status == TagModel("3 changed", tint: .orange, systemImage: "pencil"))
        #expect(model.attentionTags.isEmpty)
        #expect(model.deleteWarnings == ["3 uncommitted changes will be lost (git worktree remove --force)."])
    }

    @Test func mergedWorktree() {
        var worktree = WorktreeFixture.linked
        worktree.isMerged = true
        worktree.changedFiles = 2

        let model = row(worktree)

        #expect(model.icon == "checkmark.seal.fill")
        #expect(model.iconHint == "Finished: merged or the remote branch is deleted")
        #expect(model.iconTint == .purple)
        #expect(model.status == TagModel("2 changed", tint: .orange, systemImage: "pencil"))
        #expect(model.attentionTags == [merged])
        #expect(model.defaultDeleteBranch)
    }

    @Test func upstreamGoneWorktree() {
        var worktree = WorktreeFixture.linked
        worktree.isUpstreamGone = true

        let model = row(worktree)

        #expect(model.icon == "checkmark.seal.fill")
        #expect(model.status == clean)
        #expect(model.attentionTags == [remoteDeleted])
        #expect(model.defaultDeleteBranch)
    }

    @Test func mergedWinsOverADeletedRemoteBranch() {
        var worktree = WorktreeFixture.linked
        worktree.isMerged = true
        worktree.isUpstreamGone = true

        let model = row(worktree)

        #expect(model.attentionTags == [merged])
    }

    @Test func bootstrapAndMergedAreTheTwoAttentionTags() {
        var worktree = WorktreeFixture.linked
        worktree.needsBootstrap = true
        worktree.isMerged = true
        worktree.isUpstreamGone = true
        worktree.isLocked = true

        let model = row(worktree)

        #expect(model.bootstrapTag == bootstrapTag)
        #expect(model.attentionTags == [merged])
        #expect(model.attentionTags.count + 1 <= WorktreeRowMapper.maxAttentionTags)
        #expect(model.status == clean)
    }

    @Test func factsKeepTheirOrder() {
        var worktree = WorktreeFixture.main
        worktree.isLocked = true
        worktree.ahead = 1

        let model = WorktreeRowMapper.model(
            for: worktree,
            baseBranch: "origin/dev",
            mainCheckoutPath: WorktreeFixture.mainPath,
            derivedDataSize: 1_000,
            isBusy: false,
            isBootstrapping: false,
            isActive: false,
            isBuildSource: true,
            buildIsRunning: false,
            git: .withBootstrap,
            configActions: []
        )

        #expect(model.facts.map(\.text).prefix(4) == ["main", "build source", "locked", "↑1"])
        #expect(model.facts.count == 5)
    }

    @Test func aDeletedRemoteBranchIsNotAlsoNotPushed() {
        var gone = WorktreeFixture.linked
        gone.upstream = nil
        gone.isUpstreamGone = true
        var mergedWorktree = WorktreeFixture.linked
        mergedWorktree.upstream = nil
        mergedWorktree.isMerged = true

        #expect(row(gone).attentionTags == [remoteDeleted])
        #expect(row(gone).facts.isEmpty)
        #expect(row(mergedWorktree).attentionTags == [merged])
        #expect(row(mergedWorktree).facts.isEmpty)
    }

    @Test func notPushedWorktree() {
        var worktree = WorktreeFixture.linked
        worktree.upstream = nil
        worktree.ahead = 2

        let model = row(worktree)

        #expect(model.status == clean)
        #expect(model.attentionTags.isEmpty)
        #expect(model.facts == [
            TagModel("not pushed", tint: .orange, systemImage: "icloud.slash", hint: "The branch has no upstream on the remote"),
            TagModel("↑2", hint: "Commits ahead / behind upstream")
        ])
        #expect(model.deleteWarnings == ["The branch was never pushed. Keep the branch to keep its commits."])
    }

    @Test func aheadAndBehindTag() {
        var worktree = WorktreeFixture.linked
        worktree.ahead = 1
        worktree.behind = 4

        let model = row(worktree)

        #expect(model.facts == [TagModel("↑1 ↓4", hint: "Commits ahead / behind origin/feature/login")])
    }

    @Test func missingWorktree() {
        var worktree = WorktreeFixture.linked
        worktree.isMissing = true
        worktree.upstream = nil

        let model = row(worktree)

        #expect(model.icon == "questionmark.folder")
        #expect(model.iconHint == "The folder is gone. Prune removes the entry.")
        #expect(model.iconTint == .red)
        #expect(model.status == TagModel("folder missing", tint: .red, systemImage: "questionmark.folder"))
        #expect(model.facts.isEmpty)
        #expect(model.canBuildAndRun == false)
        #expect(model.canOpen == false)
        #expect(model.canUseAsBuildSource == false)
        #expect(model.canDelete == false)
    }

    @Test func detachedWorktree() {
        var worktree = WorktreeFixture.linked
        worktree.branch = nil
        worktree.upstream = nil

        let model = row(worktree)

        #expect(model.title == "detached @ b2c3d4e")
        #expect(model.titleCopyValue == "b2c3d4e")
        #expect(model.status == clean)
        #expect(model.facts.isEmpty)
        #expect(model.deleteBranchLabel == nil)
    }

    @Test func lockedWorktree() {
        var worktree = WorktreeFixture.linked
        worktree.isLocked = true

        let model = row(worktree)

        #expect(model.facts == [TagModel("locked", systemImage: "lock.fill", hint: "git worktree lock: protected from prune and remove")])
        #expect(model.deleteWarnings == ["The worktree is locked."])
    }

    @Test func configActionsPassThrough() {
        let model = WorktreeRowMapper.model(
            for: WorktreeFixture.linked,
            baseBranch: "origin/dev",
            mainCheckoutPath: WorktreeFixture.mainPath,
            derivedDataSize: nil,
            isBusy: false,
            isBootstrapping: false,
            isActive: false,
            isBuildSource: false,
            buildIsRunning: false,
            git: .withBootstrap,
            configActions: [.preview]
        )

        #expect(model.configActions == [.preview])
        #expect(row(WorktreeFixture.linked).configActions.isEmpty)
    }

    @Test func bootstrapStates() {
        var worktree = WorktreeFixture.linked
        worktree.needsBootstrap = true

        let needed = row(worktree)
        let running = WorktreeRowMapper.model(
            for: worktree,
            baseBranch: "origin/dev",
            mainCheckoutPath: WorktreeFixture.mainPath,
            derivedDataSize: nil,
            isBusy: false,
            isBootstrapping: true,
            isActive: false,
            isBuildSource: false,
            buildIsRunning: false,
            git: .withBootstrap,
            configActions: []
        )

        #expect(row(WorktreeFixture.linked).bootstrapTag == nil)
        #expect(row(WorktreeFixture.linked).canRunBootstrap)
        #expect(row(WorktreeFixture.main).canRunBootstrap == false)
        #expect(needed.bootstrapTag == bootstrapTag)
        #expect(needed.bootstrapTitle == "Run scripts/bootstrap.sh")
        #expect(needed.bootstrapRunningText == "Running scripts/bootstrap.sh…")
        #expect(needed.isBootstrapping == false)
        #expect(running.bootstrapTag == nil)
        #expect(running.isBootstrapping)
    }

    @Test func buildSourceBusyAndDerivedData() {
        let model = WorktreeRowMapper.model(
            for: WorktreeFixture.linked,
            baseBranch: "origin/dev",
            mainCheckoutPath: WorktreeFixture.mainPath,
            derivedDataSize: 1_200_000_000,
            isBusy: true,
            isBootstrapping: false,
            isActive: false,
            isBuildSource: true,
            buildIsRunning: true,
            git: .withBootstrap,
            configActions: []
        )

        #expect(model.isHighlighted == false)
        #expect(model.isBuildSource)
        #expect(model.isBusy)
        #expect(model.canBuildAndRun == false)
        #expect(model.facts.count == 2)
        #expect(model.facts.first == TagModel(
            "build source",
            tint: .orange,
            systemImage: "pin.fill",
            hint: "Build & Run is pinned to this checkout, also when the active checkout changes. Unpin it here or with Use Context in the Run bar"
        ))
        #expect(model.facts.last?.tint == .secondary)
        #expect(model.facts.last?.systemImage == "internaldrive")
        #expect(model.facts.last?.hint == "DerivedData of this checkout")
        #expect(model.facts.last?.text.isEmpty == false)
        #expect(model.derivedDataLabel.hasPrefix("Delete DerivedData ("))
        #expect(model.canDeleteDerivedData)
    }

    @Test func theActiveCheckoutStandsOutAndHasTheActiveTag() {
        let model = WorktreeRowMapper.model(
            for: WorktreeFixture.linked,
            baseBranch: "origin/dev",
            mainCheckoutPath: WorktreeFixture.mainPath,
            derivedDataSize: nil,
            isBusy: false,
            isBootstrapping: false,
            isActive: true,
            isBuildSource: false,
            buildIsRunning: false,
            git: .withBootstrap,
            configActions: []
        )

        #expect(model.isHighlighted)
        #expect(model.facts.first?.text == "active")
        #expect(model.facts.first?.tint == .blue)
        #expect(model.canMakeActive == false)
        #expect(model.canUseAsBuildSource == false)
    }

    @Test func anotherCheckoutCanBeMadeActiveUnlessItsFolderIsMissing() {
        #expect(row(WorktreeFixture.linked).canMakeActive)
        #expect(row(WorktreeFixture.linked).facts.contains { $0.text == "active" } == false)
        var missing = WorktreeFixture.linked
        missing.isMissing = true
        #expect(row(missing).canMakeActive == false)
    }

    @Test func pathOutsideTheMainCheckoutIsAbbreviated() {
        let model = WorktreeRowMapper.model(
            for: WorktreeFixture.nested,
            baseBranch: "origin/dev",
            mainCheckoutPath: nil,
            derivedDataSize: nil,
            isBusy: false,
            isBootstrapping: false,
            isActive: false,
            isBuildSource: false,
            buildIsRunning: false,
            git: .withBootstrap,
            configActions: []
        )

        #expect(model.displayPath == WorktreeFixture.nested.path.abbreviatingHome)
    }

    private func row(_ worktree: Worktree) -> WorktreeRowModel {
        WorktreeRowMapper.model(
            for: worktree,
            baseBranch: "origin/dev",
            mainCheckoutPath: WorktreeFixture.mainPath,
            derivedDataSize: nil,
            isBusy: false,
            isBootstrapping: false,
            isActive: false,
            isBuildSource: false,
            buildIsRunning: false,
            git: .withBootstrap,
            configActions: []
        )
    }
}
