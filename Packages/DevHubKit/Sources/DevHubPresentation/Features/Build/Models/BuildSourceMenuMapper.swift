import Foundation
import DevHubDomain
import DevHubUI

enum BuildSourceMenuMapper {
    typealias Resolution = BuildSourceResolver.BuildSourceResolution

    static func model(source: BuildSourceChoice, resolution: Resolution, context: Resolution, worktrees: [Worktree], mainCheckoutPath: String, projectName: String) -> BuildSourceMenuModel {
        let pinnedPath = source.isPinned && resolution.createsWorktree == false ? resolution.path : nil
        let main = worktrees.first(where: \.isMain)
        return BuildSourceMenuModel(
            badge: CheckoutBadgeMapper.buildSource(source, resolution: resolution, context: context, worktrees: worktrees),
            useContextTitle: "Use Context · \(CheckoutBadgeMapper.checkoutText(.context, resolution: context, worktrees: worktrees))",
            canUseContext: source.isPinned,
            pinTitle: "Pin Another Checkout",
            main: context.path == mainCheckoutPath ? nil : BuildSourceMenuModel.Item(
                path: mainCheckoutPath,
                title: "Main checkout · \(main?.displayName ?? projectName)",
                icon: pinnedPath == mainCheckoutPath ? "pin.fill" : WorkContextLabelMapper.mainIcon
            ),
            worktreesTitle: "Worktrees",
            worktrees: worktrees
                .filter { $0.isMain == false && $0.isMissing == false && $0.path != context.path }
                .map { BuildSourceMenuModel.Item(path: $0.path, title: $0.displayName, icon: $0.path == pinnedPath ? "pin.fill" : WorkContextLabelMapper.worktreeIcon) },
            otherBranchTitle: "Pin Other Branch…"
        )
    }

    static func oneRunNote(_ oneRun: BuildSourceChoice?, resolution: Resolution?, buildSource: Resolution, source: BuildSourceChoice, isRunning: Bool, worktrees: [Worktree]) -> BuildSourceNoteModel? {
        guard let oneRun, let resolution, resolution.path != buildSource.path || resolution.createsWorktree else { return nil }
        let verb = isRunning ? "Building from" : "Built from"
        let exception = source.isPinned ? "not the pinned source" : "not the context"
        let buildText = source.isPinned
            ? "Pinned: \(CheckoutBadgeMapper.checkoutText(source, resolution: buildSource, worktrees: worktrees))"
            : "Context · \(buildSource.label)"
        return BuildSourceNoteModel(
            text: "\(verb) \(CheckoutBadgeMapper.checkoutText(oneRun, resolution: resolution, worktrees: worktrees)) (\(exception))",
            hint: "Build & Run from a row builds that checkout once. ⌘R builds \(buildText) again."
        )
    }
}
