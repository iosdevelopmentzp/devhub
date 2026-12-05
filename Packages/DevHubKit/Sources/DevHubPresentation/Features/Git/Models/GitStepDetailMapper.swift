import Foundation
import DevHubDomain
import DevHubUI

enum GitStepDetailMapper {

    static func detail(for step: FlowStep.ID, snapshot: GitSnapshot, hasCodeHost: Bool, hasCircleCI: Bool, words: CodeHostWords) -> GitStepDetailModel {
        GitStepDetailModel(stepID: step, content: content(for: step, snapshot: snapshot, hasCodeHost: hasCodeHost, hasCircleCI: hasCircleCI, words: words))
    }

    private static func content(for step: FlowStep.ID, snapshot: GitSnapshot, hasCodeHost: Bool, hasCircleCI: Bool, words: CodeHostWords) -> GitStepDetailModel.Content {
        let canAskHost = hasCodeHost && snapshot.branch != nil
        switch step {
        case "changes":
            return .actions(text: changesText(snapshot), changesActions(snapshot))
        case "push":
            return .actions(text: pushText(snapshot), pushActions(snapshot))
        case "checks" where hasCircleCI:
            return .checks
        default:
            return canAskHost ? .request : .note(noHostText(snapshot, words: words))
        }
    }

    private static func changesText(_ snapshot: GitSnapshot) -> String {
        if let operation = snapshot.operation {
            return "\(operation.capitalized) in progress"
        }
        return snapshot.changedFiles == 0 ? "No local changes" : CountText.count(snapshot.changedFiles, "changed file")
    }

    private static func changesActions(_ snapshot: GitSnapshot) -> [GitStepActionModel] {
        var actions = [
            GitStepActionModel(id: .showChanges, title: "Show Changes", systemImage: "list.bullet", hint: "Open the Changes section: stage files and commit", isDisabled: false),
        ]
        if snapshot.changedFiles > 0, snapshot.operation == nil {
            actions.append(
                GitStepActionModel(id: .stash, title: "Stash…", systemImage: "tray.and.arrow.down", hint: "Put away all local changes, untracked files too. git stash push --include-untracked", isDisabled: false)
            )
        }
        return actions
    }

    private static func pushText(_ snapshot: GitSnapshot) -> String {
        guard snapshot.branch != nil else { return "Detached HEAD: no branch to push" }
        guard let upstream = snapshot.upstream else { return "Not pushed yet. Push creates the remote branch." }
        switch (snapshot.ahead, snapshot.behind) {
        case (0, 0): return "Even with \(upstream)"
        case (let ahead, 0): return "\(CountText.count(ahead, "commit")) to push to \(upstream)"
        case (0, let behind): return "\(CountText.count(behind, "commit")) to pull from \(upstream)"
        case (let ahead, let behind): return "\(ahead) to push, \(behind) to pull: \(upstream) moved too"
        }
    }

    private static func pushActions(_ snapshot: GitSnapshot) -> [GitStepActionModel] {
        [
            GitStepActionModel(
                id: .push,
                title: "Push",
                systemImage: "arrow.up",
                hint: snapshot.upstream == nil ? "Publish this branch. git push -u <remote> <branch>" : "Send your commits. git push",
                isDisabled: snapshot.branch == nil || (snapshot.upstream != nil && snapshot.ahead == 0)
            ),
            GitStepActionModel(
                id: .pull,
                title: "Pull",
                systemImage: "arrow.down",
                hint: "Fast-forward this branch from its remote. git pull --ff-only",
                isDisabled: snapshot.upstream == nil || snapshot.behind == 0
            ),
        ]
    }

    private static func noHostText(_ snapshot: GitSnapshot, words: CodeHostWords) -> String {
        guard snapshot.branch != nil else { return "Detached HEAD: no \(words.request) to show" }
        return "The remote of this checkout is not on GitHub or GitLab"
    }
}
