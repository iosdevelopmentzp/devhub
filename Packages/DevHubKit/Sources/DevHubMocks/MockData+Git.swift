import Foundation
import DevHubDomain

extension MockData {
    package static let myEmail = "alex@example.com"
    package static let otherEmail = "sam@example.com"

    package static let branchAuthors: [String: [BranchAuthorCommit]] = [
        "0362516c73ac02ae16961be5dce11137392a397a": [
            BranchAuthorCommit(email: myEmail, isMerge: false),
            BranchAuthorCommit(email: myEmail, isMerge: false),
        ],
        "7d7d7d7d7d7d7d7d7d7d7d7d7d7d7d7d7d7d7d7d": [
            BranchAuthorCommit(email: myEmail, isMerge: false),
            BranchAuthorCommit(email: otherEmail, isMerge: false),
        ],
        "9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e9e": [
            BranchAuthorCommit(email: myEmail, isMerge: false),
        ],
    ]
}
