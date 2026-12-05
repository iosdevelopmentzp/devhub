import DevHubDomain
import DevHubUI
import Testing
@testable import DevHubPresentation

@Suite struct HomeSummaryMapperTests {
    @Test func theMainCheckoutShowsTheHouseAndThePath() {
        let model = map(checkout: WorktreeFixture.main, path: WorktreeFixture.mainPath)

        #expect(model.name == ProjectFixture.exampleApp.name)
        #expect(model.path == WorktreeFixture.mainPath)
        #expect(model.pathText == ProjectPath(WorktreeFixture.mainPath).abbreviated)
        #expect(model.checkoutIcon == WorkContextLabelMapper.mainIcon)
        #expect(model.checkoutTint == .secondary)
        #expect(model.finderHint == "Open the main checkout in Finder")
        #expect(model.xcodeHint == "Open the main checkout in Xcode")
        #expect(model.terminalHint == "Open the main checkout in Terminal")
    }

    @Test func anActiveWorktreeShowsAnOrangeStackAndNamesTheWorktree() {
        let model = map(checkout: WorktreeFixture.linked, path: WorktreeFixture.linked.path)

        #expect(model.path == WorktreeFixture.linked.path)
        #expect(model.checkoutIcon == WorkContextLabelMapper.worktreeIcon)
        #expect(model.checkoutTint == .orange)
        #expect(model.finderHint == "Open the worktree \(WorktreeFixture.linked.displayName) in Finder")
        #expect(model.checkoutHint.hasPrefix("Worktree: "))
    }

    @Test func theHostIconNamesTheHost() {
        #expect(map(checkout: nil, path: WorktreeFixture.mainPath, words: .gitHub).hostHint == "Open in GitHub: the repository page")
        #expect(map(checkout: nil, path: WorktreeFixture.mainPath, words: .gitLab).hostHint == "Open in GitLab: the repository page")
    }

    @Test func theAIMarkStartsASessionInTheActiveCheckout() {
        let model = map(checkout: WorktreeFixture.linked, path: WorktreeFixture.linked.path)

        #expect(model.launchRequest.touchpoint == .session)
        #expect(model.launchRequest.checkout == .path(WorktreeFixture.linked.path))
        #expect(model.launchRequest == AILaunchRequestMapper.session(path: WorktreeFixture.linked.path, branch: "feature/login"))
    }

    @Test func thePreviewIsAWorktree() {
        #expect(HomeSummaryModel.preview.checkoutTint == .orange)
        #expect(HomeSummaryModel.preview.launchRequest.touchpoint == .session)
    }

    private func map(checkout: Worktree?, path: String, words: CodeHostWords = .gitHub) -> HomeSummaryModel {
        HomeSummaryMapper.model(
            projectName: ProjectFixture.exampleApp.name,
            checkoutPath: path,
            branch: checkout?.branch,
            label: WorkContextLabelMapper.label(path: path, worktree: checkout, mainCheckoutPath: WorktreeFixture.mainPath),
            words: words
        )
    }
}
