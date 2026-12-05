import DevHubDomain
import Foundation
import Testing

@Suite struct SemanticVersionTests {
    @Test(arguments: [
        ("1.2.3", SemanticVersion(major: 1, minor: 2, patch: 3, preRelease: nil)),
        ("v2.0", SemanticVersion(major: 2, minor: 0, patch: 0, preRelease: nil)),
        ("7", SemanticVersion(major: 7, minor: 0, patch: 0, preRelease: nil)),
        ("1.0.0-beta.2", SemanticVersion(major: 1, minor: 0, patch: 0, preRelease: "beta.2")),
        ("3.1.4+build.9", SemanticVersion(major: 3, minor: 1, patch: 4, preRelease: nil)),
    ])
    func readsAVersion(text: String, version: SemanticVersion) {
        #expect(SemanticVersion(text) == version)
    }

    @Test(arguments: ["", "main", "1.x", "1..2", "a1b2c3d"])
    func refusesTextThatIsNoVersion(text: String) {
        #expect(SemanticVersion(text) == nil)
    }

    @Test func comparesByNumbersThenPreRelease() throws {
        let versions = try ["1.10.0", "1.2.0", "1.2.0-rc.1", "1.2.0-beta.10", "1.2.0-beta.2", "0.9.9"].map { try #require(SemanticVersion($0)) }

        #expect(versions.sorted().map(text) == ["0.9.9", "1.2.0-beta.2", "1.2.0-beta.10", "1.2.0-rc.1", "1.2.0", "1.10.0"])
    }

    @Test(arguments: [
        ("7.10.0", "~> 7.11", false),
        ("7.11.4", "~> 7.11", true),
        ("8.0.0", "~> 7.11", false),
        ("1.2.9", "~> 1.2.3", true),
        ("1.3.0", "~> 1.2.3", false),
        ("1.9.0", "~> 1", true),
        ("2.0.0", "~> 1", false),
        ("2.0.0", ">= 1.0, < 2.0", false),
        ("1.5.0", ">= 1.0, < 2.0", true),
        ("1.0.0", "= 1.0", true),
        ("1.0.1", "1.0", false),
        ("1.0.1", "!= 1.0.0", true),
        ("1.0.0", "> 1.0.0", false),
        ("1.0.0", "<= 1.0.0", true),
        ("1.0.0", "", true),
    ])
    func checksAPodRule(version: String, rule: String, fits: Bool) throws {
        #expect(try #require(SemanticVersion(version)).satisfies(rule) == fits)
    }

    @Test func aRuleThatIsNotUnderstoodGivesNoAnswer() throws {
        #expect(try #require(SemanticVersion("1.0.0")).satisfies("~> latest") == nil)
    }

    private func text(_ version: SemanticVersion) -> String {
        "\(version.major).\(version.minor).\(version.patch)" + (version.preRelease.map { "-\($0)" } ?? "")
    }
}
