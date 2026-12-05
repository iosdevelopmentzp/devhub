import Foundation
import DevHubDomain

enum GitMineBranchesMapper {

    static func locals(_ branches: [GitBranch], sort: GitBranchSort, ownership: (GitBranchTip?) -> GitBranchOwnership) -> [GitMineEntry<GitBranch>] {
        entries(
            sorted(branches, sort: sort, name: \.name, date: \.commitDate, visit: { $0.lastVisited ?? $0.commitDate }),
            tip: tip(of:),
            ownership: ownership
        )
    }

    static func remotes(_ branches: [RemoteBranch], sort: GitBranchSort, ownership: (GitBranchTip?) -> GitBranchOwnership) -> [GitMineEntry<RemoteBranch>] {
        entries(
            sorted(branches, sort: sort.effective(isRemote: true), name: \.name, date: \.commitDate, visit: \.commitDate),
            tip: tip(of:),
            ownership: ownership
        )
    }

    static func tips(locals: [GitBranch], remotes: [RemoteBranch]) -> [GitBranchTip] {
        locals.compactMap(tip(of:)) + remotes.compactMap(tip(of:))
    }

    static func tip(of branch: GitBranch) -> GitBranchTip? {
        branch.tipHash.map { GitBranchTip(hash: $0, email: branch.authorEmail) }
    }

    static func tip(of branch: RemoteBranch) -> GitBranchTip? {
        branch.tipHash.map { GitBranchTip(hash: $0, email: branch.authorEmail) }
    }

    private static func entries<Branch>(_ branches: [Branch], tip: (Branch) -> GitBranchTip?, ownership: (GitBranchTip?) -> GitBranchOwnership) -> [GitMineEntry<Branch>] {
        branches.compactMap { branch in
            switch ownership(tip(branch)) {
            case .mine: GitMineEntry(branch: branch, isChecking: false)
            case .checking: GitMineEntry(branch: branch, isChecking: true)
            case .notMine: nil
            }
        }
    }

    private static func sorted<Branch>(_ branches: [Branch], sort: GitBranchSort, name: (Branch) -> String, date: (Branch) -> Date?, visit: (Branch) -> Date?) -> [Branch] {
        switch sort {
        case .name:
            branches.sorted { name($0).localizedStandardCompare(name($1)) == .orderedAscending }
        case .lastChange:
            branches.sorted { (date($0) ?? .distantPast) > (date($1) ?? .distantPast) }
        case .lastVisit:
            branches.sorted { (visit($0) ?? .distantPast) > (visit($1) ?? .distantPast) }
        }
    }
}
