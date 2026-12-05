import Foundation
import DevHubDomain
import DevHubUI

enum CheckoutBadgeMapper {
    typealias Resolution = BuildSourceResolver.BuildSourceResolution

    static func buildSource(_ source: BuildSourceChoice, resolution: Resolution, context: Resolution, worktrees: [Worktree]) -> CheckoutBadgeModel {
        let contextText = checkoutText(.context, resolution: context, worktrees: worktrees)
        guard source.isPinned else {
            return CheckoutBadgeModel(
                text: "Context · \(resolution.label)",
                icon: resolution.worktreeID == nil ? WorkContextLabelMapper.mainIcon : WorkContextLabelMapper.worktreeIcon,
                tint: .secondary,
                isMain: resolution.worktreeID == nil,
                isPinned: false,
                hint: "Build source: the active checkout, \(contextText). It follows the checkout in the header. Click to pin another checkout.",
                useContextHint: nil
            )
        }
        let pinnedText = checkoutText(source, resolution: resolution, worktrees: worktrees)
        return CheckoutBadgeModel(
            text: "Pinned: \(pinnedText)",
            icon: "pin.fill",
            tint: .orange,
            isMain: source == .main,
            isPinned: true,
            hint: "Build source: pinned to \(pinnedText). ⌘R builds it, also when the active checkout changes. A branch without a worktree gets one on the next run.",
            useContextHint: "Remove the pin and build the active checkout, \(contextText)"
        )
    }

    static func checkoutText(_ source: BuildSourceChoice, resolution: Resolution, worktrees: [Worktree]) -> String {
        switch source {
        case .main:
            mainText(worktrees.first(where: \.isMain))
        case .context, .worktree, .branch:
            if resolution.createsWorktree {
                "Branch · \(resolution.label)"
            } else if resolution.worktreeID != nil {
                "Worktree · \(resolution.label)"
            } else {
                "Main checkout · \(resolution.label)"
            }
        }
    }

    private static func mainText(_ main: Worktree?) -> String {
        guard let main else { return "Main checkout" }
        return "Main checkout · \(main.displayName)"
    }
}
