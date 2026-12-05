import Testing
import DevHubDomain
@testable import DevHubData

@Suite struct HomebrewInfoParserTests {
    @Test func theDescriptionsOfFormulaeAndCasksAreKeptByName() {
        #expect(HomebrewInfoParser.summaries(HomebrewFixture.info) == [
            "gh": "GitHub command-line tool",
            "openssl@3": "Cryptography and SSL/TLS Toolkit",
            "font-jetbrains-mono": "Typeface for developers",
        ])
    }

    @Test func brokenJSONGivesNoDescriptions() {
        #expect(HomebrewInfoParser.summaries("Error: no network").isEmpty)
    }
}
