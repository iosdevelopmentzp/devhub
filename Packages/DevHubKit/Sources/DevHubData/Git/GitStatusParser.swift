import Foundation
import DevHubDomain

enum GitStatusParser {

    static func parse(_ output: String) -> [GitFileChange] {
        var entries = output.split(separator: "\0", omittingEmptySubsequences: true).map(String.init)[...]
        var changes: [GitFileChange] = []
        while let entry = entries.popFirst() {
            guard entry.count > 3 else { continue }
            let x = entry[entry.startIndex]
            let y = entry[entry.index(after: entry.startIndex)]
            let path = String(entry.dropFirst(3))
            let original = x == "R" || x == "C" ? entries.popFirst() : nil
            if x == "?" {
                changes.append(GitFileChange(path: path, originalPath: nil, area: .untracked, kind: .untracked))
            } else if x == "U" || y == "U" || (x == "A" && y == "A") || (x == "D" && y == "D") {
                changes.append(GitFileChange(path: path, originalPath: nil, area: .conflicted, kind: .conflicted))
            } else {
                if x != " " {
                    changes.append(GitFileChange(path: path, originalPath: original, area: .staged, kind: GitChangeKind(letter: x)))
                }
                if y != " " {
                    changes.append(GitFileChange(path: path, originalPath: nil, area: .unstaged, kind: GitChangeKind(letter: y)))
                }
            }
        }
        return changes
    }

    static func checkout(_ output: String) -> CheckoutStatus {
        var branch: String?
        var local = BranchStatus.Local(head: "", upstream: nil, isUpstreamGone: false, ahead: 0, behind: 0, changedFiles: 0)
        var hasCounts = false
        var changedFiles = 0
        for line in output.split(separator: "\n").map(String.init) {
            if let value = field("# branch.oid ", in: line) {
                local.head = value == "(initial)" ? "" : String(value.prefix(9))
            } else if let value = field("# branch.head ", in: line) {
                branch = value == "(detached)" ? nil : value
            } else if let value = field("# branch.upstream ", in: line) {
                local.upstream = value
            } else if let value = field("# branch.ab ", in: line) {
                let counts = value.split(separator: " ").map { Int($0.dropFirst()) ?? 0 }
                local.ahead = counts.first ?? 0
                local.behind = counts.dropFirst().first ?? 0
                hasCounts = true
            } else if Self.entryPrefixes.contains(where: line.hasPrefix) {
                changedFiles += 1
            }
        }
        local.isUpstreamGone = local.upstream != nil && hasCounts == false
        local.changedFiles = changedFiles
        return CheckoutStatus(branch: branch, local: local)
    }

    private static let entryPrefixes = ["1 ", "2 ", "u ", "? "]

    private static func field(_ prefix: String, in line: String) -> String? {
        line.hasPrefix(prefix) ? String(line.dropFirst(prefix.count)) : nil
    }
}
