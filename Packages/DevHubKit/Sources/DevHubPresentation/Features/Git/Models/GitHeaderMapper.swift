import Foundation
import DevHubDomain
import DevHubUI

enum GitHeaderMapper {

    static func model(
        for snapshot: GitSnapshot,
        baseName: String,
        ticket: TicketSettings,
        words: CodeHostWords,
        checkoutPath: String,
        conflictedFiles: [String],
        pills: [ConfigActionItemModel]
    ) -> GitHeaderModel {
        let branch = snapshot.branch ?? ""
        let actions = actions(snapshot, baseName: baseName)
        return GitHeaderModel(
            branchTitle: snapshot.branch ?? "detached HEAD",
            branchCopyValue: snapshot.branch ?? snapshot.head,
            head: snapshot.head,
            ticket: snapshot.branch.flatMap { TicketMapper.model(for: [$0], ticket: ticket) },
            upstreamFact: upstreamFact(snapshot),
            baseFact: baseFact(snapshot, baseName: baseName),
            stashFact: stashFact(snapshot),
            operationText: snapshot.operation.map { "\($0.capitalized) in progress. Resolve conflicts in the terminal or Xcode, then continue." },
            canContinueOperation: snapshot.operation == "rebase",
            conflictsLaunch: conflictsLaunch(snapshot, checkoutPath: checkoutPath, files: conflictedFiles),
            primaryActions: actions.filter { primaryIDs.contains($0.id) },
            moreActions: actions.filter { primaryIDs.contains($0.id) == false },
            pills: pills,
            webBranch: snapshot.webURL == nil ? nil : snapshot.branch,
            newPullRequestHint: "New \(words.request) for \(branch): title, description and labels here, pushes first when needed",
            branchOnWebHint: "Open \(branch) in \(words.kind == nil ? "the browser" : words.name)",
            forcePushMessage: "Force push \(branch)? The remote branch is replaced with your local one. --force-with-lease refuses when someone else pushed meanwhile.",
            rebaseMessage: "Rebase \(branch) on \(snapshot.baseBranch)? \(snapshot.behindBase) new commits come in. Local changes are stashed and restored. After that you need a force push."
        )
    }

    static func fetchedText(_ date: Date) -> String {
        "fetched \(date.relativeDescription)"
    }

    static let primaryIDs: [GitHeaderAction] = [.fetch, .pull, .push, .rebase]

    // MARK: Facts

    private static func upstreamFact(_ snapshot: GitSnapshot) -> TagModel? {
        guard let upstream = snapshot.upstream else { return nil }
        return TagModel(upstream, systemImage: "icloud", hint: "The remote branch of this branch. Click to copy.")
    }

    private static func baseFact(_ snapshot: GitSnapshot, baseName: String) -> TagModel? {
        guard snapshot.branch != nil else { return nil }
        let base = snapshot.baseBranch
        var parts: [String] = []
        if snapshot.behindBase > 0 {
            parts.append("\(snapshot.behindBase) behind")
        }
        if snapshot.aheadOfBase > 0 {
            parts.append("\(snapshot.aheadOfBase) ahead of \(base)")
        } else if parts.isEmpty == false {
            parts[parts.count - 1] += " \(base)"
        }
        guard parts.isEmpty == false else {
            return TagModel("even with \(base)", systemImage: "arrow.triangle.branch", hint: "This branch has the same commits as \(base)")
        }
        var hints: [String] = []
        if snapshot.behindBase > 0 {
            hints.append("\(base) has \(snapshot.behindBase) commits this branch does not have. Rebase on \(baseName) brings them in.")
        }
        if snapshot.aheadOfBase > 0 {
            hints.append("\(snapshot.aheadOfBase) commits of this branch are not in \(base).")
        }
        return TagModel(parts.joined(separator: " · "), systemImage: "arrow.triangle.branch", hint: hints.joined(separator: " "))
    }

    private static func stashFact(_ snapshot: GitSnapshot) -> TagModel? {
        guard snapshot.stashCount > 0 else { return nil }
        return TagModel(
            "\(snapshot.stashCount) stashed",
            systemImage: "tray.full",
            hint: "\(CountText.count(snapshot.stashCount, "entry", "entries")) in git stash, shared by all worktrees. Click to see them."
        )
    }

    // MARK: AI launch

    private static func conflictsLaunch(_ snapshot: GitSnapshot, checkoutPath: String, files: [String]) -> AILaunchRequest? {
        guard let operation = snapshot.operation, files.isEmpty == false else { return nil }
        let branch = snapshot.branch ?? snapshot.head
        return AILaunchRequest(
            touchpoint: .conflicts,
            problemKey: AILaunchProblemKeyPolicy.key([checkoutPath, operation, snapshot.baseBranch] + files),
            subject: branch,
            count: files.count,
            checkout: .path(checkoutPath),
            facts: .text((["Files with conflicts:"] + files.map { "- \($0)" }).joined(separator: "\n")),
            values: [
                "operation": operation,
                "branch": branch,
                "base_branch": snapshot.baseBranch,
                "checkout_path": checkoutPath,
            ]
        )
    }

    // MARK: Actions

    private static func actions(_ snapshot: GitSnapshot, baseName: String) -> [GitHeaderActionModel] {
        let hasBranch = snapshot.branch != nil
        var items = [
            GitHeaderActionModel(
                id: .fetch,
                title: "Fetch",
                systemImage: "arrow.down.circle",
                hint: "Download new commits and branches from the remote. git fetch --prune <remote>",
                isDisabled: false
            ),
            GitHeaderActionModel(
                id: .pull,
                title: "Pull",
                systemImage: "arrow.down",
                hint: "Fast-forward this branch from its remote. git pull --ff-only",
                isDisabled: snapshot.upstream == nil
            ),
            GitHeaderActionModel(
                id: .push,
                title: "Push",
                systemImage: "arrow.up",
                hint: snapshot.upstream == nil ? "Publish this branch. git push -u <remote> <branch>" : "Send your commits. git push",
                isDisabled: hasBranch == false
            ),
            GitHeaderActionModel(
                id: .rebase,
                title: "Rebase on \(baseName)…",
                systemImage: "arrow.triangle.merge",
                hint: "Fetch \(baseName) and replay your commits on top of it. Asks first. git rebase --autostash \(snapshot.baseBranch)",
                isDisabled: hasBranch == false || snapshot.operation != nil
            ),
            GitHeaderActionModel(
                id: .forcePush,
                title: "Force Push…",
                systemImage: "arrow.up.square",
                hint: "Replace the remote branch with yours. Asks first. git push --force-with-lease",
                isDisabled: hasBranch == false
            ),
            GitHeaderActionModel(
                id: .updateBase,
                title: "Update \(baseName)",
                systemImage: "arrow.down.to.line",
                hint: "Fast-forward the local \(baseName) branch without switching to it",
                isDisabled: false
            ),
        ]
        if snapshot.changedFiles > 0 {
            items.append(
                GitHeaderActionModel(
                    id: .stash,
                    title: "Stash…",
                    systemImage: "tray.and.arrow.down",
                    hint: "Put away all local changes, untracked files too, with an optional message. git stash push --include-untracked",
                    isDisabled: false
                )
            )
        } else if snapshot.stashCount > 0 {
            items.append(
                GitHeaderActionModel(
                    id: .popStash,
                    title: "Pop Stash",
                    systemImage: "tray.and.arrow.up",
                    hint: "Bring back the newest stash. git stash pop",
                    isDisabled: false
                )
            )
        }
        return items
    }
}
