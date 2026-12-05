import Foundation

package struct BranchAuthorCommit: Hashable, Sendable {
    package var email: String
    package var isMerge: Bool

    package init(email: String, isMerge: Bool) {
        self.email = email
        self.isMerge = isMerge
    }
}
