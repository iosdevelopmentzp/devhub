import DevHubDomain
import Foundation
import Testing
@testable import DevHubData

@Suite struct BranchAuthorsParserTests {
    @Test func readsTheEmailAndMarksMergeCommits() {
        let output = "alex@example.com\tp1\nsam@example.com\tp2 p3\nalex@example.com\t\n"

        #expect(BranchAuthorsParser.parse(output) == [
            BranchAuthorCommit(email: "alex@example.com", isMerge: false),
            BranchAuthorCommit(email: "sam@example.com", isMerge: true),
            BranchAuthorCommit(email: "alex@example.com", isMerge: false),
        ])
    }

    @Test func anEmptyOutputHasNoCommits() {
        #expect(BranchAuthorsParser.parse("").isEmpty)
    }
}
