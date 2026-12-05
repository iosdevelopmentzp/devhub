import Foundation
import Testing
@testable import DevHubDomain

@Suite struct BuildSourceChoiceTests {
    @Test func pinsAreTheChoicesOtherThanTheContext() {
        #expect(BuildSourceChoice.context.isPinned == false)
        #expect(BuildSourceChoice.main.isPinned)
        #expect(BuildSourceChoice.worktree("/worktrees/feature").isPinned)
        #expect(BuildSourceChoice.branch("feature").isPinned)
    }

    @Test func aPinSurvivesTheCodec() throws {
        let pins: [BuildSourceChoice] = [.main, .worktree("/worktrees/feature"), .branch("feature/ABC-123-short-title")]

        let decoded = try pins.map { try JSONDecoder().decode(BuildSourceChoice.self, from: JSONEncoder().encode($0)) }

        #expect(decoded == pins)
    }
}
