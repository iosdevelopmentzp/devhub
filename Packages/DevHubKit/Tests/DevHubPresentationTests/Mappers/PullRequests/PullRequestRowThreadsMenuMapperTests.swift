import DevHubDomain
import Foundation
import Testing
@testable import DevHubPresentation

@Suite struct PullRequestRowThreadsMenuMapperTests {
    @Test func theTitleCountsThreadsAndNamesTheTool() {
        #expect(PullRequestRowThreadsMenuMapper.title(count: 1, tool: .claude) == "Fix 1 Thread with Claude Code")
        #expect(PullRequestRowThreadsMenuMapper.title(count: 3, tool: .copilot) == "Fix 3 Threads with Copilot CLI")
    }

    @Test func noRequestWithoutLoadedThreads() {
        let request = PullRequestSummaryFixture.request(iid: 7, source: "x", state: .opened, threadCount: 2)

        #expect(PullRequestRowThreadsMenuMapper.launchRequest(for: request, threads: nil, words: .gitLab) == nil)
        #expect(PullRequestRowThreadsMenuMapper.launchRequest(for: request, threads: [], words: .gitLab) == nil)
    }

    @Test func loadedThreadsCountMoreThanTheList() throws {
        let request = PullRequestSummaryFixture.request(iid: 7, source: "x", state: .opened, threadCount: 1)
        let threads = ["a", "b"].map { ReviewThread(id: $0, noteID: nil, author: "alex", body: "Fix", filePath: nil, line: nil, isOnOldLine: false, replies: []) }

        let menu = try #require(PullRequestRowThreadsMenuMapper.menu(for: request, threads: threads, tool: .claude, words: .gitLab))

        #expect(menu.entries.first == .launch(.claude, title: "Fix 2 Threads with Claude Code"))
        #expect(menu.request?.subject == "!7")
    }
}
