import DevHubUI
import Testing
@testable import DevHubPresentation

@Suite struct PullRequestDetailsHeaderMapperTests {
    @Test func theHeaderTakesTheTitleThePeopleAndTheState() {
        let model = PullRequestDetailsHeaderMapper.model(for: .preview)

        #expect(model.title == "ABC-2324: Paid call payment")
        #expect(model.reference == "!1842")
        #expect(model.author == "sam")
        #expect(model.sourceBranch == "feature/ABC-2324-paid-call")
        #expect(model.targetBranch == "dev")
        #expect(model.status == TagModel("Open", tint: .blue, systemImage: "arrow.triangle.pull", hint: "State of !1842: Open"))
        #expect(model.ticket == .preview)
        #expect(model.factsText == "updated 12 min ago · +120 −30 · 7 files · 3 commits")
        #expect(model.labels == ["feature"])
    }

    @Test func noDateAndNoStatsGiveNoFacts() {
        var row = PullRequestRowModel.preview
        row.dateText = nil
        row.statsText = nil

        #expect(PullRequestDetailsHeaderMapper.model(for: row).factsText == nil)
    }

    @Test func thePreviewMatchesTheMapper() {
        #expect(PullRequestDetailsHeaderModel.preview == PullRequestDetailsHeaderMapper.model(for: .preview))
    }
}
