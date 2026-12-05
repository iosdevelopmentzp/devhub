import Foundation
import Testing
@testable import DevHubDomain

@Suite struct AILaunchProblemKeyPolicyTests {
    @Test func theSamePartsGiveTheSameKeyAndOtherPartsAnother() {
        #expect(AILaunchProblemKeyPolicy.key(["a", "b"]) == AILaunchProblemKeyPolicy.key(["a", "b"]))
        #expect(AILaunchProblemKeyPolicy.key(["a", "b"]) != AILaunchProblemKeyPolicy.key(["ab"]))
        #expect(AILaunchProblemKeyPolicy.key([]) == "cbf29ce484222325")
    }
}
