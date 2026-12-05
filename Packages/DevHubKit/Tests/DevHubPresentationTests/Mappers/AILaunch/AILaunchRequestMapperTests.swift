import Foundation
import Testing
import DevHubDomain
@testable import DevHubPresentation

@Suite struct AILaunchRequestMapperTests {
    @Test func aBuildSendsItsErrorsAndTheLog() {
        let request = AILaunchRequestMapper.build(scheme: "App", checkoutPath: ProjectSample.path, branch: "dev", issues: AILaunchSample.issues, log: ["line"])

        #expect(request.touchpoint == .buildErrors)
        #expect(request.count == 1)
        #expect(request.subject == "dev")
        #expect(request.checkout == .path(ProjectSample.path))
        #expect(request.attachments.map(\.kind) == [.buildLog])
        #expect(request.values["scheme"] == "App")
        #expect(request.values["checkout_path"] == ProjectSample.path)
    }

    @Test func theProblemKeyChangesWithTheErrors() {
        let one = AILaunchRequestMapper.build(scheme: "App", checkoutPath: "/p", branch: nil, issues: AILaunchSample.issues, log: [])
        let same = AILaunchRequestMapper.build(scheme: "App", checkoutPath: "/p", branch: nil, issues: AILaunchSample.issues, log: ["other log"])
        let other = AILaunchRequestMapper.build(scheme: "App", checkoutPath: "/p", branch: nil, issues: Array(AILaunchSample.issues.prefix(1)), log: [])

        #expect(one.problemKey == same.problemKey)
        #expect(one.problemKey != other.problemKey)
        #expect(one.attachments.isEmpty)
        #expect(one.subject == "p")
    }

    @Test func failedTestsSendTheBundleAsALinkAndOnlyPicturesOfFailures() {
        var run = TestRun(scheme: "App", simulatorName: "iPhone", startedAt: Date(timeIntervalSince1970: 0), phase: .finished(.failed, Date(timeIntervalSince1970: 1)))
        run.failed = 1
        run.failures = [TestFailure(test: "LoginTests.testWrong", file: "LoginTests.swift", path: nil, line: 4, message: "not equal")]
        run.resultBundlePath = "/tmp/run.xcresult"
        run.attachments = [
            TestAttachment(testIdentifier: "LoginTests/testWrong()", name: "Screen", path: "/tmp/a/screen.png", isAssociatedWithFailure: true),
            TestAttachment(testIdentifier: "LoginTests/testOther()", name: "Other", path: "/tmp/a/other.png", isAssociatedWithFailure: false),
            TestAttachment(testIdentifier: "LoginTests/testWrong()", name: "Log", path: "/tmp/a/log.txt", isAssociatedWithFailure: true),
        ]

        let request = AILaunchRequestMapper.tests(run: run, worktree: WorktreeSample.feature)

        #expect(request.touchpoint == .failedTests)
        #expect(request.count == 1)
        #expect(request.checkout == .path(WorktreeSample.feature.path))
        #expect(request.attachments.map(\.kind) == [.resultBundle, .testPictures])
        #expect(request.attachments.last?.fileName == "attachments/1-screen.png")
        #expect(request.values["worktree_path"] == WorktreeSample.feature.path)
    }

    @Test func aCrashSendsACopyOfTheReport() {
        let report = CrashReport(path: "/r/App.ips", processName: "App", bundleID: "com.example.app", appVersion: "1.0", date: Date(timeIntervalSince1970: 0), simulatorID: nil, exceptionType: "EXC_BAD_ACCESS", signal: nil, subtype: nil, messages: [], frames: [])

        let request = AILaunchRequestMapper.crash(report, checkoutPath: ProjectSample.path, branch: "dev")

        #expect(request.touchpoint == .crash)
        #expect(request.subject == "App")
        #expect(request.attachments == [AIAttachment(kind: .crashReport, title: "crash report", fileName: "crash.ips", content: .file("/r/App.ips"))])
        #expect(request.values["bundle_id"] == "com.example.app")
    }

    @Test func reviewThreadsRunInTheWorktreeOfTheSourceBranch() {
        let thread = ReviewThread(id: "t1", noteID: 1, author: "lee", body: "Rename", createdAt: nil, filePath: "a.swift", line: 3, isOnOldLine: false, replies: [])
        let summary = PullRequestSummaryFixture.open

        let request = AILaunchRequestMapper.reviewThreads(summary, threads: [thread], reference: "!21", noun: "merge request")

        #expect(request.touchpoint == .reviewThreads)
        #expect(request.checkout == .branch(summary.sourceBranch))
        #expect(request.count == 1)
        #expect(request.subject == "!21")
        #expect(request.values["pr"] == "!21")
        #expect(request.values["base_branch"] == summary.targetBranch)
    }

    @Test func anActionKeepsItsTitleAsTheLabel() {
        let request = AILaunchRequestMapper.action(title: "Triage with Claude", prompt: "Read it.", folder: ProjectSample.path, branch: "dev", actionID: "triage", values: ["branch": "dev"])

        #expect(request.touchpoint == .session)
        #expect(request.label == "Triage with Claude")
        #expect(request.checkout == .path(ProjectSample.path))
    }
}
