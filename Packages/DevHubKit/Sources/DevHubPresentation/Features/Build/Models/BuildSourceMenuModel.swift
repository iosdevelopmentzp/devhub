import Foundation
import DevHubDomain
import DevHubUI

struct BuildSourceMenuModel: Equatable {
    struct Item: Identifiable, Equatable {
        var id: String { path }
        var path: String
        var title: String
        var icon: String
    }

    var badge: CheckoutBadgeModel
    var useContextTitle: String
    var canUseContext: Bool
    var pinTitle: String
    var main: Item?
    var worktreesTitle: String
    var worktrees: [Item]
    var otherBranchTitle: String

    static let preview = BuildSourceMenuModel(
        badge: .preview,
        useContextTitle: "Use Context · Main checkout · main",
        canUseContext: true,
        pinTitle: "Pin Another Checkout",
        main: nil,
        worktreesTitle: "Worktrees",
        worktrees: [Item(path: "/Users/alex/example-app/.worktrees/ABC-123", title: "feature/ABC-123-short-title", icon: "pin.fill")],
        otherBranchTitle: "Pin Other Branch…"
    )
}
