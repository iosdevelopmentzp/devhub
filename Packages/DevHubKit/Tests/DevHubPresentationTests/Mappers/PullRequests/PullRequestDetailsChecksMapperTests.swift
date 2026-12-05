import DevHubDomain
import DevHubUI
import Testing
@testable import DevHubPresentation

@Suite struct PullRequestDetailsChecksMapperTests {
    @Test func allGreenFoldsToThePassedCountAndTheDuration() {
        let groups = [group(status: .success, jobs: [job(.success), job(.success), job(.skipped)]), group(status: .success, jobs: [job(.success)])]

        #expect(PullRequestDetailsChecksMapper.foldedText(for: groups, durationText: "9 m") == "3 passed · 9 m")
        #expect(PullRequestDetailsChecksMapper.foldedText(for: groups, durationText: nil) == "3 passed")
    }

    @Test func anAllowedFailureStillFolds() {
        let groups = [group(status: .success, jobs: [job(.success), job(.failed, allowed: true)])]

        #expect(PullRequestDetailsChecksMapper.foldedText(for: groups, durationText: nil) == "1 passed")
    }

    @Test(arguments: [CheckStatus.failed, .running, .pending, .canceled, .manual])
    func anythingButGreenStaysOpen(status: CheckStatus) {
        let byGroup = [group(status: status, jobs: [job(.success)])]
        let byJob = [group(status: .success, jobs: [job(.success), job(status)])]

        #expect(PullRequestDetailsChecksMapper.foldedText(for: byGroup, durationText: "9 m") == nil)
        #expect(PullRequestDetailsChecksMapper.foldedText(for: byJob, durationText: "9 m") == nil)
    }

    @Test func noJobsStayOpen() {
        #expect(PullRequestDetailsChecksMapper.foldedText(for: [], durationText: "9 m") == nil)
        #expect(PullRequestDetailsChecksMapper.foldedText(for: [group(status: .success, jobs: [])], durationText: "9 m") == nil)
    }

    @Test func failedJobsCountWithoutAllowedFailuresOrTheLinksWithoutJobs() {
        let groups = [group(status: .failed, jobs: [job(.failed), job(.failed, allowed: true), job(.success)]), group(status: .failed, jobs: [job(.failed)])]
        let links = [PullRequestDetailsModel.JobLink(title: "lint", url: nil), PullRequestDetailsModel.JobLink(title: "unit", url: nil)]

        #expect(PullRequestDetailsChecksMapper.failedJobCount(in: groups, links: []) == 2)
        #expect(PullRequestDetailsChecksMapper.failedJobCount(in: [], links: links) == 2)
        #expect(PullRequestDetailsChecksMapper.failedJobCount(in: [], links: []) == 0)
    }

    private func group(status: CheckStatus, jobs: [PipelineJobRowModel]) -> PipelineJobGroupModel {
        PipelineJobGroupModel(id: "g", title: "g", icon: "circle", tint: .secondary, statusText: "", jobs: jobs, status: status)
    }

    private func job(_ status: CheckStatus, allowed: Bool = false) -> PipelineJobRowModel {
        var job = PipelineJobRowModel.preview
        job.status = status
        job.allowedToFailText = allowed ? "allowed to fail" : nil
        return job
    }
}
