import Foundation
import DevHubDomain
import DevHubUI

struct ContextChipCheckoutRow: Identifiable, Equatable {
    let id: Worktree.ID
    var title: String
    var icon: String
    var isActive: Bool
    var isEnabled: Bool
}
