import Foundation
import DevHubDomain
import DevHubUI

struct ContextChipMenuModel: Equatable {
    var header: String
    var checkouts: [ContextChipCheckoutRow]
    var branchActions: [ContextChipAction]
    var openActions: [ContextChipAction]
}
