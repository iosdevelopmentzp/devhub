import Foundation
import Testing
import DevHubDomain
@testable import DevHubPresentation

@MainActor
@Suite struct DevEnvironmentTextTests {
    @Test(arguments: [
        ("/Users/alex/.zshrc", "~/.zshrc"),
        ("/Users/alex", "~"),
        ("/Users/alexander/.zshrc", "/Users/alexander/.zshrc"),
        ("/opt/homebrew/bin", "/opt/homebrew/bin"),
    ])
    func aPathInTheHomeStartsWithATilde(path: String, shown: String) {
        #expect(DevEnvironmentText.tilde(path, home: "/Users/alex") == shown)
    }

    @Test func theAgeSaysWhenNothingIsReadYet() {
        #expect(DevEnvironmentText.readAge(nil, isReading: false) == "Not read yet")
        #expect(DevEnvironmentText.readAge(.now, isReading: true) == "Reading…")
        #expect(DevEnvironmentText.readAge(.now, isReading: false).hasPrefix("Read "))
    }

    @Test func aSourceWithoutALineNamesOnlyTheFile() {
        #expect(DevEnvironmentText.source(DevEnvironmentPathSource(file: "/etc/paths", line: nil), home: "/Users/alex") == "added by /etc/paths")
        #expect(DevEnvironmentText.source(nil, home: "/Users/alex") == nil)
    }
}
