import DevHubDomain
import DevHubUI
import Foundation
import Testing
@testable import DevHubPresentation

@Suite struct PullRequestCompactRowMapperTests {
    @Test func signalsKeepOnlyConflictsAndAutoMerge() {
        let request = PullRequestSummaryFixture.request(
            iid: 7,
            source: "x",
            state: .opened,
            author: "sam",
            hasConflicts: true,
            pipeline: PipelineInfo(status: .success, webURL: nil, updatedAt: nil),
            approvedBy: ["lee", "kim"],
            threadCount: 3,
            resolvedThreadCount: 1,
            isAutoMergeEnabled: true
        )

        let signals = PullRequestCompactRowMapper.signals(for: request, words: .gitLab)

        #expect(signals.map(\.systemImage) == ["exclamationmark.triangle.fill", "clock.badge.checkmark"])
        #expect(signals.map(\.tint) == [.red, .secondary])
    }

    @Test func aClosedRequestHasNoSignals() {
        let merged = PullRequestSummaryFixture.request(iid: 8, source: "y", state: .merged, author: "sam", hasConflicts: true, threadCount: 2)

        #expect(PullRequestCompactRowMapper.signals(for: merged, words: .gitLab).isEmpty)
    }

    @Test func modelTakesTheRowFactsAndTheStateColumnAndHidesTheAuthorInMine() {
        let request = PullRequestSummaryFixture.request(iid: 7, source: "x", state: .opened, author: "me", updatedAt: Date(timeIntervalSinceNow: -60))
        let row = PullRequestRowModel.preview
        let context = PullRequestRowContext(username: "me", scope: .mine, seenAt: nil, now: .now, isMainCheckoutClean: true, ticket: .standard, words: .gitLab, staleDays: 14, hiddenFiles: [], watchedIDs: [])

        let model = PullRequestCompactRowMapper.model(for: request, row: row, context: context)

        #expect(model.id == row.id)
        #expect(model.reference == row.reference)
        #expect(model.title == row.title)
        #expect(model.isNew == row.isNew)
        #expect(model.avatarName == row.avatarName)
        #expect(model.stateTag == row.stateTag)
        #expect(model.status == row.status)
        #expect(model.pipelineURL == row.pipelineURL)
        #expect(model.author == "")
    }

    @Test func thePreviewUsesTheSampleStateColumn() {
        #expect(PullRequestCompactRowModel.preview.status == .preview)
    }
}
