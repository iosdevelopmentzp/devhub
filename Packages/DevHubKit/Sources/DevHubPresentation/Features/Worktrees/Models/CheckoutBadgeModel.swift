import Foundation
import DevHubDomain
import DevHubUI

struct CheckoutBadgeModel: Equatable {
    var text: String
    var icon: String
    var tint: Tint
    var isMain: Bool
    var isPinned: Bool
    var hint: String
    var useContextHint: String?

    static let preview = CheckoutBadgeModel(
        text: "Pinned: Worktree · feature/ABC-123-short-title",
        icon: "pin.fill",
        tint: .orange,
        isMain: false,
        isPinned: true,
        hint: "Build source: pinned to Worktree · feature/ABC-123-short-title. ⌘R builds it, also when the active checkout changes. A branch without a worktree gets one on the next run.",
        useContextHint: "Remove the pin and build the active checkout, Main checkout · main"
    )

    static let contextPreview = CheckoutBadgeModel(
        text: "Context · main",
        icon: "house",
        tint: .secondary,
        isMain: true,
        isPinned: false,
        hint: "Build source: the active checkout, Main checkout · main. It follows the checkout in the header. Click to pin another checkout.",
        useContextHint: nil
    )
}
