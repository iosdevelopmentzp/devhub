import DevHubDomain
import DevHubUI
import Testing
@testable import DevHubPresentation

@Suite struct PullRequestLocalStateMapperTests {
    @Test func theBranchOfTheActiveCheckoutIsActive() {
        #expect(state("feature/a", activeBranch: "feature/a", path: nil) == .active(path: "/repo", isMain: true))
        #expect(state("feature/a", activePath: "/wt/a", activeBranch: nil, path: "/wt/a") == .active(path: "/wt/a", isMain: false))
    }

    @Test func theMainCheckoutIsNotActiveWhenAWorktreeIs() {
        #expect(state("dev", activePath: "/wt/a", activeBranch: "feature/a", path: "/repo") == .mainCheckout(path: "/repo"))
    }

    @Test func aBranchWithAnotherCheckoutHasAWorktree() {
        #expect(state("feature/a", activeBranch: "dev", path: "/wt/a") == .worktree(path: "/wt/a"))
    }

    @Test func aLocalBranchWithoutCheckoutIsLocal() {
        #expect(state("feature/a", activeBranch: "dev", path: nil, local: ["feature/a"]) == .local)
        #expect(state("feature/b", activeBranch: "dev", path: nil, local: ["feature/a"]) == .none)
    }

    @Test func theActiveTagNamesTheCheckout() {
        let main = PullRequestLocalStateMapper.tag(for: .active(path: "/repo", isMain: true))
        let worktree = PullRequestLocalStateMapper.tag(for: .active(path: "/wt/a", isMain: false))

        #expect(main?.text == "active")
        #expect(main?.tint == .blue)
        #expect(main?.hint == "The source branch is in the active checkout: the main checkout")
        #expect(worktree?.hint == "The source branch is in the active checkout: the worktree /wt/a")
    }

    @Test func otherCheckoutsHaveATealTag() {
        #expect(PullRequestLocalStateMapper.tag(for: .mainCheckout(path: "/repo"))?.text == "main checkout")
        #expect(PullRequestLocalStateMapper.tag(for: .worktree(path: "/wt/a"))?.text == "worktree")
        #expect(PullRequestLocalStateMapper.tag(for: .local)?.tint == .teal)
        #expect(PullRequestLocalStateMapper.tag(for: .none) == nil)
    }

    @Test func makeActiveIsOfferedForAnotherCheckoutOnly() {
        #expect(PullRequestLocalStateMapper.checkoutPath(of: .mainCheckout(path: "/repo")) == "/repo")
        #expect(PullRequestLocalStateMapper.checkoutPath(of: .worktree(path: "/wt/a")) == "/wt/a")
        #expect(PullRequestLocalStateMapper.checkoutPath(of: .active(path: "/repo", isMain: true)) == nil)
        #expect(PullRequestLocalStateMapper.checkoutPath(of: .local) == nil)
    }

    private func state(_ branch: String, activePath: String = "/repo", activeBranch: String?, path: String?, local: Set<String> = []) -> PullRequestLocalState {
        PullRequestLocalStateMapper.state(for: branch, activePath: activePath, activeBranch: activeBranch, localBranches: local, checkoutPath: path, mainCheckoutPath: "/repo")
    }
}
