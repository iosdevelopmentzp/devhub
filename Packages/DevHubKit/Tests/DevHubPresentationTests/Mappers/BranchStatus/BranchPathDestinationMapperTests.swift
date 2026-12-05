import DevHubDomain
import DevHubUI
import Testing
@testable import DevHubPresentation

@Suite struct BranchPathDestinationMapperTests {
    @Test func changesOpenTheChangesOfGitAndPushTheGitTab() {
        #expect(BranchPathDestinationMapper.destination(for: "changes", status: .preview) == .gitChanges)
        #expect(BranchPathDestinationMapper.destination(for: "push", status: .preview) == .git)
    }

    @Test func requestChecksReviewAndMergeOpenTheRequest() {
        for step in ["request", "checks", "review", "merge"] {
            #expect(BranchPathDestinationMapper.destination(for: step, status: .preview) == .pullRequest(1842))
        }
    }

    @Test func withoutARequestTheListOpens() {
        let status = BranchStatus.unknown(branch: "feature/ABC-123-short-title")

        #expect(BranchPathDestinationMapper.destination(for: "request", status: status) == .pullRequests)
        #expect(BranchPathDestinationMapper.destination(for: "checks", status: status) == .pullRequests)
    }

    @Test func everyStepOfEveryStyleHasADestination() {
        for style in BranchPathStyle.allCases {
            for step in BranchPathMapper.steps(for: .preview, style: style, words: .gitHub) {
                let destination = BranchPathDestinationMapper.destination(for: step.id, status: .preview)
                #expect([.gitChanges, .git, .pullRequest(1842)].contains(destination))
            }
        }
    }
}
