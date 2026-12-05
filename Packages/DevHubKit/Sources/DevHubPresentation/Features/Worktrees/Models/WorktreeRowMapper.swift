import Foundation
import DevHubDomain
import DevHubUI

enum WorktreeRowMapper {
    static let maxAttentionTags = 2

    static func model(
        for worktree: Worktree,
        baseBranch: String,
        mainCheckoutPath: String?,
        derivedDataSize: Int64?,
        isBusy: Bool,
        isBootstrapping: Bool,
        isActive: Bool,
        isBuildSource: Bool,
        buildIsRunning: Bool,
        git: GitSettings,
        configActions: [ConfigActionItemModel]
    ) -> WorktreeRowModel {
        let bootstrapTag = isBootstrapping || worktree.needsBootstrap == false ? nil : bootstrapTag(git.worktrees)
        return WorktreeRowModel(
            id: worktree.id,
            title: worktree.displayName,
            titleCopyValue: worktree.branch ?? worktree.head,
            path: worktree.path,
            pathCopyLabel: worktree.path.abbreviatingHome,
            displayPath: displayPath(for: worktree, mainCheckoutPath: mainCheckoutPath),
            head: worktree.head,
            branch: worktree.branch,
            lastCommit: worktree.lastCommit.isEmpty ? nil : worktree.lastCommit,
            lastActivityText: worktree.lastActivity?.relativeDescription,
            commitLine: commitLine(for: worktree),
            icon: icon(for: worktree),
            iconHint: iconHint(for: worktree),
            iconTint: iconTint(for: worktree),
            isHighlighted: isActive,
            status: status(for: worktree),
            attentionTags: attentionTags(for: worktree, baseBranch: baseBranch, remote: git.remote, hasBootstrapTag: bootstrapTag != nil),
            facts: facts(for: worktree, isActive: isActive, isBuildSource: isBuildSource, derivedDataSize: derivedDataSize),
            isBootstrapping: isBootstrapping,
            bootstrapTag: bootstrapTag,
            canRunBootstrap: git.worktrees.bootstrap != nil && worktree.isMain == false && worktree.isMissing == false,
            bootstrapTitle: "Run \(git.worktrees.bootstrap ?? "Bootstrap")",
            bootstrapRunningText: "Running \(git.worktrees.bootstrap ?? "bootstrap")…",
            isBusy: isBusy,
            isBuildSource: isBuildSource,
            canMakeActive: isActive == false && worktree.isMissing == false,
            canBuildAndRun: worktree.isMissing == false && buildIsRunning == false,
            canOpen: worktree.isMissing == false,
            canUseAsBuildSource: worktree.isMissing == false && isActive == false,
            buildAndRunTint: .green,
            deleteTint: .red,
            canDelete: worktree.isMain == false && worktree.isMissing == false,
            deleteTitle: "Delete worktree \(worktree.displayName)?",
            deleteWarnings: WorktreeCleanupPolicy.deleteWarnings(for: worktree),
            defaultDeleteBranch: WorktreeCleanupPolicy.defaultDeleteBranch(for: worktree),
            derivedDataLabel: derivedDataLabel(size: derivedDataSize),
            canDeleteDerivedData: derivedDataSize != nil,
            deleteBranchLabel: worktree.branch.map { "Delete branch \($0)" },
            configActions: configActions
        )
    }

    private static func commitLine(for worktree: Worktree) -> String? {
        guard worktree.lastCommit.isEmpty == false else { return nil }
        return [worktree.lastActivity?.relativeDescription, worktree.lastCommit].compactMap { $0 }.joined(separator: " · ")
    }

    private static func bootstrapTag(_ settings: WorktreeSettings) -> TagModel {
        TagModel(
            "needs bootstrap",
            tint: .orange,
            systemImage: "wrench.and.screwdriver",
            hint: "\(settings.bootstrapMarker ?? "The marker") is missing in this worktree. Click to run \(settings.bootstrap ?? "the bootstrap script")."
        )
    }

    private static func displayPath(for worktree: Worktree, mainCheckoutPath: String?) -> String {
        guard worktree.isMain == false, let mainCheckoutPath else {
            return worktree.path.abbreviatingHome
        }
        let prefix = mainCheckoutPath + "/"
        guard worktree.path.hasPrefix(prefix) else { return worktree.path.abbreviatingHome }
        return String(worktree.path.dropFirst(prefix.count))
    }

    private static func icon(for worktree: Worktree) -> String {
        if worktree.isMain { return "house.fill" }
        if worktree.isMissing { return "questionmark.folder" }
        if worktree.isFinished { return "checkmark.seal.fill" }
        return "arrow.triangle.branch"
    }

    private static func iconHint(for worktree: Worktree) -> String {
        if worktree.isMain { return "Main checkout" }
        if worktree.isMissing { return "The folder is gone. Prune removes the entry." }
        if worktree.isFinished { return "Finished: merged or the remote branch is deleted" }
        return "Linked worktree"
    }

    private static func iconTint(for worktree: Worktree) -> Tint {
        if worktree.isMissing { return .red }
        if worktree.isFinished { return .purple }
        if worktree.isDirty { return .orange }
        return worktree.isMain ? .indigo : .blue
    }

    private static func status(for worktree: Worktree) -> TagModel {
        if worktree.isMissing {
            return TagModel("folder missing", tint: .red, systemImage: "questionmark.folder")
        }
        if worktree.isDirty {
            return TagModel("\(worktree.changedFiles) changed", tint: .orange, systemImage: "pencil")
        }
        return TagModel("clean", tint: .green, systemImage: "checkmark")
    }

    private static func attentionTags(for worktree: Worktree, baseBranch: String, remote: String, hasBootstrapTag: Bool) -> [TagModel] {
        let candidates = [branchTag(for: worktree, baseBranch: baseBranch, remote: remote)].compactMap { $0 }
        return Array(candidates.prefix(maxAttentionTags - (hasBootstrapTag ? 1 : 0)))
    }

    private static func branchTag(for worktree: Worktree, baseBranch: String, remote: String) -> TagModel? {
        if worktree.isMerged {
            return TagModel("merged into \(BranchName(baseBranch, remote: remote).local)", tint: .purple, systemImage: "arrow.triangle.merge")
        }
        if worktree.isUpstreamGone {
            return TagModel("remote branch deleted", tint: .purple, systemImage: "icloud.slash")
        }
        return nil
    }

    private static func facts(for worktree: Worktree, isActive: Bool, isBuildSource: Bool, derivedDataSize: Int64?) -> [TagModel] {
        var facts: [TagModel] = []
        if isActive {
            facts.append(TagModel("active", tint: .blue, systemImage: "scope", hint: "The active checkout: Home, Git, scripts and the palette work here"))
        }
        if worktree.isMain {
            facts.append(TagModel("main", tint: .indigo, hint: "The main checkout of the project"))
        }
        if isBuildSource {
            facts.append(TagModel(
                "build source",
                tint: .orange,
                systemImage: "pin.fill",
                hint: "Build & Run is pinned to this checkout, also when the active checkout changes. Unpin it here or with Use Context in the Run bar"
            ))
        }
        if worktree.isLocked {
            facts.append(TagModel(
                "locked",
                systemImage: "lock.fill",
                hint: "git worktree lock: protected from prune and remove"
            ))
        }
        if worktree.upstream == nil, worktree.isMissing == false, worktree.branch != nil, worktree.isFinished == false {
            facts.append(TagModel("not pushed", tint: .orange, systemImage: "icloud.slash", hint: "The branch has no upstream on the remote"))
        }
        if worktree.ahead > 0 || worktree.behind > 0 {
            facts.append(TagModel(
                SyncText.text(ahead: worktree.ahead, behind: worktree.behind),
                hint: "Commits ahead / behind \(worktree.upstream ?? "upstream")"
            ))
        }
        if let derivedDataSize {
            facts.append(TagModel(
                ByteFormat.text(derivedDataSize),
                systemImage: "internaldrive",
                hint: "DerivedData of this checkout"
            ))
        }
        return facts
    }

    private static func derivedDataLabel(size: Int64?) -> String {
        guard let size else { return "No DerivedData found" }
        return "Delete DerivedData (\(ByteFormat.text(size)))"
    }
}
