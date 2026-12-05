import DevHubDomain
import Foundation
import Testing
@testable import DevHubData

@Suite struct GlabAccountEmailsParserTests {
    @Test func readsTheEmailTheCommitEmailAndThePublicEmail() throws {
        let data = Data(#"{"username": "alex", "email": "alex@example.com", "commit_email": "alex@users.example.com", "public_email": ""}"#.utf8)

        #expect(try GlabAccountEmailsParser.emails(from: data) == ["alex@example.com", "alex@users.example.com"])
    }

    @Test func anUnexpectedAnswerThrows() {
        #expect(throws: PullRequestError.self) {
            try GlabAccountEmailsParser.emails(from: Data("[]".utf8))
        }
    }
}
