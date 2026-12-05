import DevHubDomain
import Foundation
import Testing
@testable import DevHubData

@Suite struct GhAccountEmailsParserTests {
    @Test func addsTheNoReplyAddressesToThePublicEmail() throws {
        let data = Data(#"{"id": 42, "login": "alex", "email": "alex@example.com"}"#.utf8)

        #expect(try GhAccountEmailsParser.emails(from: data) == [
            "alex@example.com",
            "42+alex@users.noreply.github.com",
            "alex@users.noreply.github.com",
        ])
    }

    @Test func aHiddenEmailLeavesTheNoReplyAddresses() throws {
        let data = Data(#"{"id": 42, "login": "alex", "email": null}"#.utf8)

        #expect(try GhAccountEmailsParser.emails(from: data) == ["42+alex@users.noreply.github.com", "alex@users.noreply.github.com"])
    }

    @Test func anUnexpectedAnswerThrows() {
        #expect(throws: PullRequestError.self) {
            try GhAccountEmailsParser.emails(from: Data("[]".utf8))
        }
    }
}
