import Foundation

package struct AILaunchReviewFacts: Hashable, Sendable {
    package var reference: String
    package var title: String
    package var sourceBranch: String
    package var targetBranch: String
    package var url: String?
    package var threads: [ReviewThread]

    package init(reference: String, title: String, sourceBranch: String, targetBranch: String, url: String?, threads: [ReviewThread]) {
        self.reference = reference
        self.title = title
        self.sourceBranch = sourceBranch
        self.targetBranch = targetBranch
        self.url = url
        self.threads = threads
    }
}
