import Foundation
import DevHubDomain

enum BranchAuthorsParser {
    static func parse(_ output: String) -> [BranchAuthorCommit] {
        output.split(separator: "\n").compactMap { line -> BranchAuthorCommit? in
            let fields = line.split(separator: "\t", maxSplits: 1, omittingEmptySubsequences: false).map(String.init)
            guard fields.isEmpty == false else { return nil }
            let parents = fields.count > 1 ? fields[1].split(separator: " ").count : 0
            return BranchAuthorCommit(email: fields[0], isMerge: parents > 1)
        }
    }
}
