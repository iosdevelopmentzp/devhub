import DevHubTestSupport
import Foundation
import Testing
@testable import DevHubData

@Suite struct AIActivityTranscriptLocatorTests {
    private let directory: TemporaryDirectory
    private let locator: AIActivityTranscriptLocator

    init() throws {
        directory = try TemporaryDirectory()
        locator = AIActivityTranscriptLocator(root: directory.url)
    }

    @Test func theFolderNameReplacesEverySignWithADash() {
        #expect(AIActivityTranscriptLocator.folderName(for: "/Users/alex/Projects/example-app.worktrees/ABC-123") == "-Users-alex-Projects-example-app-worktrees-ABC-123")
    }

    @Test func findsTheTranscriptInTheFolderOfItsDirectory() throws {
        let expected = try directory.write("{}\n", to: "-Users-alex-Projects-example-app/s1.jsonl")

        #expect(locator.transcript(sessionID: "s1", folder: "/Users/alex/Projects/example-app")?.resolvingSymlinksInPath() == expected.resolvingSymlinksInPath())
    }

    @Test func findsATranscriptThatLivesInAnotherFolder() throws {
        let moved = try directory.write("{}\n", to: "-Users-alex-Projects/s1.jsonl")

        #expect(locator.transcript(sessionID: "s1", folder: "/Users/alex/Projects/example-app")?.resolvingSymlinksInPath() == moved.resolvingSymlinksInPath())
    }

    @Test func aMissingOrUnsafeSessionHasNoTranscript() throws {
        _ = try directory.write("{}\n", to: "-Users-alex/s1.jsonl")

        #expect(locator.transcript(sessionID: "s2", folder: "/Users/alex") == nil)
        #expect(locator.transcript(sessionID: "../s1", folder: "/Users/alex") == nil)
    }
}
