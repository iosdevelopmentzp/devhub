import Foundation
import Testing
@testable import DevHubDomain

@Suite struct AISessionFolderPolicyTests {
    @Test func theNameHasTheTimeTheTouchpointAndAShortID() throws {
        let name = AISessionFolderPolicy.name(date: Date(timeIntervalSince1970: 0), timeZone: try #require(TimeZone(identifier: "UTC")), touchpoint: .buildErrors, id: "A1B2-C3D4-E5F6")

        #expect(name == "1970-01-01-000000-buildErrors-a1b2c3")
    }

    @Test func theProjectFolderIsTheLastPathComponent() {
        #expect(AISessionFolderPolicy.projectFolderName("/Users/me/Projects/example-app") == "example-app")
    }
}
