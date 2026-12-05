import Testing
import DevHubDomain
@testable import DevHubData

@Suite struct HomebrewOutdatedParserTests {
    @Test func formulaeAndCasksGiveTheInstalledAndTheLatestVersion() throws {
        #expect(try HomebrewOutdatedParser.packages(HomebrewFixture.outdated) == [
            DevEnvironmentOutdatedPackage(name: "gh", installed: "2.80.0", latest: "2.81.0", isCask: false),
            DevEnvironmentOutdatedPackage(name: "node", installed: "24.8.0", latest: "24.9.0", isCask: false),
            DevEnvironmentOutdatedPackage(name: "font-jetbrains-mono", installed: "2.304", latest: "2.305", isCask: true),
        ])
    }

    @Test func brokenJSONThrows() {
        #expect(throws: DevEnvironmentError.self) {
            try HomebrewOutdatedParser.packages("Error: no network")
        }
    }
}
