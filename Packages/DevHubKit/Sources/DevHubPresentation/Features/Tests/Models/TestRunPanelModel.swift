import Foundation
import DevHubUI

struct TestRunPanelModel: Equatable {
    var title: String
    var detail: String?
    var icon: String
    var tint: Tint
    var status: TagModel
    var isRunning: Bool
    var step: String?
    var failuresTitle: String?
    var failures: [TestFailureRowModel]
    var slowestTitle: String?
    var slowest: [TestSlowRowModel] = []
    var issuesTitle: String?
    var issues: [BuildIssueRowModel]
    var resultBundlePath: String?
    var canRunAgain: Bool
    var runFailedTitle: String?
    var canFix: Bool
    var sections: [TestRunPanelSection] = []

    static let preview = TestRunPanelModel(
        title: "Tests · ExampleApp",
        detail: "11 passed · 1 failed · 1 skipped · 4.2 s · iPhone 16 Pro",
        icon: "xmark.diamond.fill",
        tint: .red,
        status: TagModel("1 failed", tint: .red, systemImage: "xmark.diamond.fill"),
        isRunning: false,
        step: nil,
        failuresTitle: "1 failed test",
        failures: [.preview],
        slowestTitle: "Slowest tests",
        slowest: [.preview],
        issuesTitle: nil,
        issues: [],
        resultBundlePath: "/tmp/DevHub-tests/ExampleApp.xcresult",
        canRunAgain: true,
        runFailedTitle: "Run 1 Failed Again",
        canFix: true,
        sections: [.failures, .slowest]
    )
}
