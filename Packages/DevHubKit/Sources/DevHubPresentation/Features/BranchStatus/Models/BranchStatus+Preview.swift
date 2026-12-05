import Foundation
import DevHubDomain

extension BranchStatus {
    static let preview = BranchStatus(
        branch: "feature/ABC-123-short-title",
        checkout: Checkout(path: "~/Projects/example-app", kind: .main),
        local: Local(head: "a1b2c3d", upstream: "origin/feature/ABC-123-short-title", isUpstreamGone: false, ahead: 2, behind: 0, changedFiles: 3, aheadOfBase: 4, behindBase: 1),
        request: .value(
            Request(
                number: 1842,
                title: "ABC-123: Short title",
                state: .opened,
                isDraft: false,
                hasConflicts: false,
                approvals: 1,
                changesRequested: 0,
                webURL: URL(string: "https://github.com/example/app/pull/1842"),
                targetBranch: "main"
            )
        ),
        checks: .value(Checks(status: .failed, failedCount: 2, webURL: nil, source: .branch)),
        localReadAt: nil,
        requestReadAt: nil
    )
}
