import DevHubDomain
import DevHubUI
import Foundation
import Testing
@testable import DevHubPresentation

@Suite struct PipelineJobLaunchMapperTests {
    private let summary = PullRequestSummaryFixture.request(iid: 7, source: "feature/x", state: .opened)

    @Test func onlyAFailedJobOfAnOpenRequestGetsALaunch() {
        let groups = [group([job("a", .failed), job("b", .success), job("c", .running), job("d", .failed, allowed: true), job("e", .failed, busy: true), job("f", .canceled)])]

        let attached = PipelineJobLaunchMapper.attaching(to: groups, summary: summary, words: .gitLab)
        let merged = PipelineJobLaunchMapper.attaching(to: groups, summary: PullRequestSummaryFixture.request(iid: 7, source: "feature/x", state: .merged), words: .gitLab)

        #expect(attached[0].jobs.map { $0.launch != nil } == [true, false, false, false, false, false])
        #expect(merged[0].jobs.allSatisfy { $0.launch == nil })
    }

    @Test func aJobLaunchCarriesTheFailedStepTheTestsTheLogTheLinkAndTheArtifacts() throws {
        var failed = PipelineJobRowModel.previewCircleCI
        failed.log = .loaded("Run tests\n** TEST FAILED **")

        let request = PipelineJobLaunchMapper.request(for: failed, stage: "build-and-test", summary: summary, words: .gitHub)

        #expect(request.touchpoint == .ciJob)
        #expect(request.checkout == .branch("feature/x"))
        #expect(request.subject == "#7")
        #expect(request.values["job"] == "unit-tests")
        #expect(request.values["step"] == "Run tests (exit 65)")
        #expect(request.values["stage"] == "build-and-test")
        guard case .text(let facts) = request.facts else {
            Issue.record("the facts are not text")
            return
        }
        #expect(facts.contains("## unit-tests"))
        #expect(facts.contains("- Stage: build-and-test"))
        #expect(facts.contains("- Failed: Run tests (exit 65)"))
        #expect(facts.contains("- Flaky: 1 of 2 flaky"))
        #expect(facts.contains("### `LoginViewModelTests.testRetryAfterTimeout` (flaky · flaked 7 times)"))
        #expect(facts.contains("> XCTAssertEqual failed: (3) is not equal to (2)"))
        #expect(request.attachments.map(\.kind) == [.jobLog, .links, .ciArtifacts])
        #expect(request.attachments[0].content == .text("Run tests\n** TEST FAILED **"))
        #expect(request.attachments[2].content == .link("https://app.circleci.example.com/artifacts/0/test-results/junit.xml"))
    }

    @Test func aLogThatWasNotReadIsNotAttached() {
        let request = PipelineJobLaunchMapper.request(for: .previewCircleCI, stage: nil, summary: summary, words: .gitHub)

        #expect(request.attachments.map(\.kind).contains(.jobLog) == false)
    }

    @Test func checksLaunchListsAtMostFiveFailedJobsAndCountsThemAll() throws {
        let jobs = (1...7).map { job("job\($0)", .failed) }

        let request = try #require(PipelineJobLaunchMapper.checksRequest(groups: [group(jobs)], links: [], summary: summary, words: .gitLab))

        #expect(request.touchpoint == .ciChecks)
        #expect(request.count == 7)
        guard case .text(let facts) = request.facts else {
            Issue.record("the facts are not text")
            return
        }
        #expect(facts.contains("## job5"))
        #expect(facts.contains("## job6") == false)
    }

    @Test func checksLaunchFallsBackToTheFailedLinks() throws {
        let links = [PullRequestDetailsModel.JobLink(title: "lint", url: URL(string: "https://gitlab.example.com/j/1")), PullRequestDetailsModel.JobLink(title: "unit", url: nil)]

        let request = try #require(PipelineJobLaunchMapper.checksRequest(groups: [], links: links, summary: summary, words: .gitLab))

        #expect(request.count == 2)
        #expect(request.attachments.map(\.content) == [.link("https://gitlab.example.com/j/1")])
    }

    @Test func noFailureOrAClosedRequestGivesNoChecksLaunch() {
        #expect(PipelineJobLaunchMapper.checksRequest(groups: [group([job("a", .success), job("b", .running)])], links: [], summary: summary, words: .gitLab) == nil)
        #expect(PipelineJobLaunchMapper.checksRequest(groups: [group([job("a", .failed)])], links: [], summary: PullRequestSummaryFixture.request(iid: 7, source: "x", state: .closed), words: .gitLab) == nil)
    }

    @Test func theProblemKeyChangesWithTheFailure() {
        var first = job("a", .failed)
        first.failureText = "exit 1"
        var second = first
        second.failureText = "exit 2"

        let one = PipelineJobLaunchMapper.request(for: first, stage: nil, summary: summary, words: .gitLab)
        let again = PipelineJobLaunchMapper.request(for: first, stage: nil, summary: summary, words: .gitLab)
        let other = PipelineJobLaunchMapper.request(for: second, stage: nil, summary: summary, words: .gitLab)

        #expect(one.problemKey == again.problemKey)
        #expect(one.problemKey != other.problemKey)
    }

    private func group(_ jobs: [PipelineJobRowModel]) -> PipelineJobGroupModel {
        PipelineJobGroupModel(id: "test", title: "test", icon: "circle", tint: .red, statusText: "", jobs: jobs, status: .failed)
    }

    private func job(_ id: String, _ status: CheckStatus, allowed: Bool = false, busy: Bool = false) -> PipelineJobRowModel {
        PipelineJobRowModel(
            id: id,
            jobID: id,
            title: id,
            icon: "circle",
            tint: .secondary,
            statusText: "",
            durationText: nil,
            allowedToFailText: allowed ? "allowed to fail" : nil,
            failureText: nil,
            url: nil,
            canShowLog: false,
            isLogOpen: false,
            log: nil,
            canRetry: false,
            retryHint: "",
            isBusy: busy,
            status: status
        )
    }
}
