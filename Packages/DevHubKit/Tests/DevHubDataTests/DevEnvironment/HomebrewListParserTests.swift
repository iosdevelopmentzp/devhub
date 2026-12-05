import Testing
import DevHubDomain
@testable import DevHubData

@Suite struct HomebrewListParserTests {
    @Test func eachLineGivesTheNameAndTheNewestVersion() {
        let versions = HomebrewListParser.versions(HomebrewFixture.formulaVersions)

        #expect(versions.map(\.name) == ["gh", "glab", "node", "openssl@3"])
        #expect(versions.map(\.version) == ["2.80.0", "1.70.0", "24.8.0", "3.5.2"])
    }

    @Test func aTapNameCountsByItsLastPart() {
        #expect(HomebrewListParser.names(HomebrewFixture.leaves) == ["glab", "gh", "node"])
    }
}
