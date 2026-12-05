import DevHubDomain
import DevHubUI
import Testing
@testable import DevHubPresentation

@Suite struct PipelineStageMapperTests {
    @Test(arguments: [
        (CheckStatus.success, FlowStepState.done),
        (.failed, .failed),
        (.running, .current),
        (.canceled, .attention),
        (.manual, .attention),
        (.pending, .idle),
        (.created, .idle),
        (.preparing, .idle),
        (.waitingForResource, .idle),
        (.scheduled, .idle),
        (.skipped, .idle),
        (.other("unknown"), .unknown),
    ])
    func theStateOfAStageComesFromItsStatus(status: CheckStatus, state: FlowStepState) {
        #expect(PipelineStageMapper.state(of: status) == state)
    }

    @Test func stagesKeepThePipelineOrder() {
        let groups = [group("build", status: .success), group("test", status: .failed), group("deploy", status: .pending)]

        let steps = PipelineStageMapper.steps(for: groups)

        #expect(steps.map(\.id) == ["build", "test", "deploy"])
        #expect(steps.map(\.title) == ["build", "test", "deploy"])
        #expect(steps.map(\.state) == [.done, .failed, .idle])
        #expect(steps.map(\.detail) == ["build status", "test status", "deploy status"])
        #expect(steps.map(\.tint) == [.green, .red, .secondary])
    }

    @Test func oneStageOrUntitledJobsGiveNoDiagram() {
        #expect(PipelineStageMapper.steps(for: [group("build", status: .success)]).isEmpty)
        #expect(PipelineStageMapper.steps(for: [group(nil, status: .success), group("test", status: .success)]).isEmpty)
        #expect(PipelineStageMapper.steps(for: []).isEmpty)
    }

    @Test func failedGroupsComeFirstAndKeepTheirOrder() {
        let groups = [group("build", status: .success), group("lint", status: .failed), group("test", status: .running), group("ui", status: .failed)]

        #expect(PipelineStageMapper.failedFirst(groups).map(\.id) == ["lint", "ui", "build", "test"])
    }

    private func group(_ title: String?, status: CheckStatus) -> PipelineJobGroupModel {
        PipelineJobGroupModel(
            id: title ?? "-",
            title: title,
            icon: "circle",
            tint: status == .success ? .green : status == .failed ? .red : .secondary,
            statusText: "\(title ?? "other") status",
            jobs: [],
            status: status
        )
    }
}
