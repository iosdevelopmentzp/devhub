import Foundation

package struct CheckoutStatus: Hashable, Sendable {
    package var branch: String?
    package var local: BranchStatus.Local

    package init(branch: String?, local: BranchStatus.Local) {
        self.branch = branch
        self.local = local
    }
}
