import DevHubDomain
import Foundation
import Testing
@testable import DevHubData

@Suite struct RemoteBranchParserTests {
    @Test func skipsHeadAndBareRemote() {
        let refs = [
            "origin/HEAD\t2000\tGitLab\th0\t<bot@example.com>\tHead",
            "origin\t2000\tGitLab\th1\t<bot@example.com>\tRemote",
            "origin/dev\t1700000000\tSam\th2\t<Sam@Example.com>\tMerge branch\twith tab",
            "origin/feature\tnot-a-date\tBob\th3\t\tWork",
            "origin/broken\t1",
        ].joined(separator: "\n")

        #expect(RemoteBranchParser.parse(refs, remote: "origin") == [
            RemoteBranch(name: "origin/dev", author: "Sam", subject: "Merge branch\twith tab", commitDate: Date(timeIntervalSince1970: 1_700_000_000), tipHash: "h2", authorEmail: "sam@example.com"),
            RemoteBranch(name: "origin/feature", author: "Bob", subject: "Work", commitDate: nil, tipHash: "h3", authorEmail: nil),
        ])
    }

    @Test func skipsTheHeadOfAnotherRemote() {
        let refs = "upstream/HEAD\t2000\tA\th\t\tHead\nupstream\t2000\tA\th\t\tRemote\nupstream/main\t2000\tA\th\t\tWork"

        #expect(RemoteBranchParser.parse(refs, remote: "upstream").map(\.name) == ["upstream/main"])
    }
}
