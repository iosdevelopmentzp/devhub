import Foundation
import DevHubDomain
import DevHubUI

enum GitSectionBarMapper {

    struct Counts: Equatable {
        var local: Int
        var remote: Int
        var changed: Int
        var hidden: Int
        var stashed: Int
    }

    static func items(_ counts: Counts) -> [SegmentedTabItem<GitStore.Section>] {
        GitStore.Section.allCases.compactMap { section in
            switch section {
            case .local: SegmentedTabItem(id: section, title: section.rawValue, badge: badge(counts.local))
            case .remote: SegmentedTabItem(id: section, title: section.rawValue, badge: badge(counts.remote))
            case .history, .reflog: SegmentedTabItem(id: section, title: section.rawValue)
            case .changes: SegmentedTabItem(id: section, title: section.rawValue, badge: badge(counts.changed))
            case .hidden: SegmentedTabItem(id: section, title: section.rawValue, badge: badge(counts.hidden))
            case .stash: counts.stashed > 0 ? SegmentedTabItem(id: section, title: section.rawValue, badge: badge(counts.stashed)) : nil
            }
        }
    }

    static func hasBranchScope(_ section: GitStore.Section) -> Bool {
        section == .local || section == .remote
    }

    static func hint(for section: GitStore.Section, historyScope: CommitHistoryStore.Scope, baseName: String) -> String {
        switch section {
        case .local: "By your last visit, from reflog"
        case .remote: "By last commit. Filter to find one."
        case .history: historyScope == .branch ? "Not in \(baseName) yet. Click a commit to see its files." : "Last 150 commits. Click a commit to see its files."
        case .reflog: "Where HEAD was: the last 200 moves. Lost commits stay here."
        case .changes: "Click a file to see its diff"
        case .hidden: "Files whose changes git does not show (skip-worktree, assume-unchanged)"
        case .stash: "Shared by all worktrees. Newest first."
        }
    }

    static func mineHint(baseRef: String, emails: Set<String>, hasEmails: Bool) -> String {
        let rule = "Mine: only the branches whose commits after \(baseRef) are all yours, newest change first."
        guard hasEmails else { return rule }
        guard emails.isEmpty == false else { return rule + " DevHub does not know your email yet: set git config user.email or git.authorEmails." }
        return rule + " Your emails: \(emails.sorted().joined(separator: ", "))."
    }

    private static func badge(_ count: Int) -> String? {
        count > 0 ? "\(count)" : nil
    }
}
