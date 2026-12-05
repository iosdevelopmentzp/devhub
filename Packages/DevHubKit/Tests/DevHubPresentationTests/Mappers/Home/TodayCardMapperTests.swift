import DevHubDomain
import DevHubUI
import Foundation
import Testing
@testable import DevHubPresentation

@Suite struct TodayCardMapperTests {
    private func failed(_ iid: Int, author: String) -> PullRequestSummary {
        PullRequestSummaryFixture.request(iid: iid, source: "b\(iid)", state: .opened, author: author, pipeline: PipelineInfo(status: .failed, webURL: nil, updatedAt: nil), title: "ABC-\(iid): Login")
    }

    private var finished: Worktree {
        var worktree = WorktreeFixture.linked
        worktree.isMerged = true
        return worktree
    }

    @Test func everyFactGivesOneItemInAFixedOrder() {
        let items = TodayCardMapper.items(
            reviewCount: 2,
            openRequests: [failed(12, author: "alex"), failed(13, author: "sam")],
            username: "alex",
            onHold: [:],
            baseBranchFailure: nil,
            worktrees: [WorktreeFixture.main, finished],
            simulators: [SimulatorFixture.iPhone, SimulatorFixture.iPad],
            words: .gitHub
        )

        #expect(items.map(\.id) == ["review", "failed", "worktrees", "simulators"])
        #expect(items[0].title == "2 pull requests wait for your review")
        #expect(items[0].target == .pullRequests(.reviewing))
        #expect(items[1].title == "#12 ABC-12: Login")
        #expect(items[1].target == .pullRequest(12))
        #expect(items[2].title == "1 finished worktree can be cleaned up")
        #expect(items[3].title == "1 simulator booted")
        #expect(items[3].detail == "iPhone 16 Pro")
    }

    @Test func severalFailedRequestsOpenTheMineScope() {
        let items = TodayCardMapper.items(reviewCount: 0, openRequests: [failed(12, author: "alex"), failed(14, author: "alex")], username: "alex", onHold: [:], baseBranchFailure: nil, worktrees: [], simulators: [], words: .gitLab)

        #expect(items.map(\.target) == [.pullRequests(.mine)])
        #expect(items[0].title == "2 of your merge requests: pipeline failed")
        #expect(items[0].detail == "!14, !12")
    }

    @Test func oneRequestOnHoldOpensThatRequest() {
        let items = TodayCardMapper.items(reviewCount: 0, openRequests: [], username: "alex", onHold: [7: ["approve-release"], 9: []], baseBranchFailure: nil, worktrees: [], simulators: [], words: .gitLab)

        #expect(items.map(\.id) == ["approval"])
        #expect(items[0].icon == "hand.raised.fill")
        #expect(items[0].tint == .orange)
        #expect(items[0].title == "approve-release of !7 waits for your approval")
        #expect(items[0].detail == "Your merge request: CircleCI holds the workflow")
        #expect(items[0].target == .pullRequest(7))
    }

    @Test func severalRequestsOnHoldOpenTheMineScope() {
        let items = TodayCardMapper.items(reviewCount: 0, openRequests: [], username: "alex", onHold: [7: ["approve-release"], 12: ["approve-release", "approve-deploy"]], baseBranchFailure: nil, worktrees: [], simulators: [], words: .gitHub)

        #expect(items[0].title == "2 of your pull requests wait for your approval")
        #expect(items[0].detail == "#12, #7")
        #expect(items[0].target == .pullRequests(.mine))
    }

    @Test func aFailedBaseBranchOpensTheGitTab() {
        let failure = BaseBranchCIFailure(branch: "dev", workflows: ["build-and-test", "nightly"], subject: "Merge pull request #1840")
        let items = TodayCardMapper.items(reviewCount: 0, openRequests: [], username: nil, onHold: [:], baseBranchFailure: failure, worktrees: [], simulators: [], words: .gitHub)

        #expect(items.map(\.id) == ["baseBranch"])
        #expect(items[0].icon == "xmark.octagon.fill")
        #expect(items[0].tint == .red)
        #expect(items[0].title == "CI of dev failed: build-and-test, nightly")
        #expect(items[0].detail == "Merge pull request #1840")
        #expect(items[0].target == .git)
        #expect(BaseBranchCIFailure(branch: "dev", workflows: [], subject: nil).title == "CI of dev failed")
    }

    @Test func nothingToDoGivesNoItems() {
        #expect(TodayCardMapper.items(reviewCount: 0, openRequests: [], username: nil, onHold: [:], baseBranchFailure: nil, worktrees: [WorktreeFixture.main], simulators: [SimulatorFixture.iPad], words: .gitHub).isEmpty)
    }

    @Test func aConnectedDeviceDoesNotCountAsABootedSimulator() {
        let items = TodayCardMapper.items(reviewCount: 0, openRequests: [], username: nil, onHold: [:], baseBranchFailure: nil, worktrees: [], simulators: [SimulatorFixture.device, SimulatorFixture.iPad], words: .gitHub)

        #expect(items.isEmpty)
    }
    // MARK: List

    private func items(_ count: Int) -> [TodayItemModel] {
        (0..<count).map { TodayItemModel(id: "item\($0)", icon: "eye.fill", tint: .blue, title: "Item \($0)", detail: nil, target: .git) }
    }

    @Test(arguments: [
        (2, false, 2, nil as String?),
        (3, false, 3, nil),
        (4, false, 3, "Show All (4)"),
        (4, true, 4, nil),
        (6, true, 4, "Show All (6)"),
    ])
    func thePanelShowsThreeRowsAndTheWindowFour(count: Int, isWindow: Bool, shown: Int, toggle: String?) {
        let list = TodayCardMapper.list(items(count), isWindow: isWindow, showsAll: false)

        #expect(list.rows.count == shown)
        #expect(list.toggleTitle == toggle)
    }

    @Test func showAllListsEveryRowAndOffersShowLess() {
        let list = TodayCardMapper.list(items(5), isWindow: false, showsAll: true)

        #expect(list.rows.map(\.id) == items(5).map(\.id))
        #expect(list.toggleTitle == "Show Less")
    }

    @Test func showAllWithFewRowsHasNoToggle() {
        #expect(TodayCardMapper.list(items(2), isWindow: false, showsAll: true).toggleTitle == nil)
    }
}
