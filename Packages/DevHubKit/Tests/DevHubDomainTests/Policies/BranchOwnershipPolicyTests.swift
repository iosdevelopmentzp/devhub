import Foundation
import Testing
@testable import DevHubDomain

@Suite struct BranchOwnershipPolicyTests {
    private static let me: Set<String> = ["alex@example.com", "42+alex@users.noreply.github.com"]

    private static func commit(_ email: String, merge: Bool = false) -> BranchAuthorCommit {
        BranchAuthorCommit(email: email, isMerge: merge)
    }

    @Test(arguments: [
        ("all commits mine", [commit("alex@example.com"), commit("Alex@Example.com")], true),
        ("one commit by someone else", [commit("alex@example.com"), commit("sam@example.com")], false),
        ("a merge commit from the base", [commit("alex@example.com"), commit("sam@example.com", merge: true)], true),
        ("only a merge commit", [commit("alex@example.com", merge: true)], false),
        ("no own commits", [], false),
        ("several emails", [commit("alex@example.com"), commit("42+alex@users.noreply.github.com")], true),
    ])
    func isMine(_ name: String, commits: [BranchAuthorCommit], expected: Bool) {
        #expect(BranchOwnershipPolicy.isMine(commits, emails: Self.me) == expected, "\(name)")
    }

    @Test func emailsAreTrimmedLowercasedAndNeedAnAt() {
        #expect(BranchOwnershipPolicy.emails([" <Alex@Example.com> ", nil, "", "not-an-email", "sam@example.com"]) == ["alex@example.com", "sam@example.com"])
    }

    @Test(arguments: [
        ("<alex@example.com>", true),
        ("SAM@example.com", false),
        (nil, false),
    ] as [(String?, Bool)])
    func theTipAuthorDecidesTheFirstPass(email: String?, expected: Bool) {
        #expect(BranchOwnershipPolicy.mayBeMine(tipEmail: email, emails: Self.me) == expected)
    }
}
