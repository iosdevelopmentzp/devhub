import Foundation
import DevHubDomain
import DevHubUI

enum PullRequestRowThreadsMenuMapper {
    static func menu(for request: PullRequestSummary, threads: [ReviewThread]?, tool: AIProvider?, words: CodeHostWords) -> PullRequestRowThreadsMenu? {
        guard request.state == .opened, let tool else { return nil }
        let count = threads?.count ?? request.openThreadCount
        guard count > 0 else { return nil }
        let tools = [tool] + AIProvider.allCases.filter { $0 != tool }
        return PullRequestRowThreadsMenu(
            summary: request,
            entries: tools.map { .launch($0, title: title(count: count, tool: $0)) } + [.checkFirst],
            request: launchRequest(for: request, threads: threads, words: words)
        )
    }

    static func title(count: Int, tool: AIProvider) -> String {
        "Fix \(CountText.count(count, "Thread")) with \(AILaunchTouchpointText.toolTitle(tool))"
    }

    static func launchRequest(for request: PullRequestSummary, threads: [ReviewThread]?, words: CodeHostWords) -> AILaunchRequest? {
        guard let threads, threads.isEmpty == false else { return nil }
        return AILaunchRequestMapper.reviewThreads(request, threads: threads, reference: words.reference(request.iid), noun: words.request)
    }
}
