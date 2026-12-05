import DevHubDomain
import Foundation
import Testing
@testable import DevHubData

@Suite struct ListeningPortFolderParserTests {
    @Test func everyPidGetsItsWorkingFolder() {
        let folders = ListeningPortFolderParser.parse(ListeningPortFixture.cwd)

        #expect(folders == [
            668: "/",
            4312: "/Users/alex/Projects/example-app/web",
            5021: "/Users/alex/Projects/example app",
        ])
    }

    @Test func emptyOutputGivesNoFolders() {
        #expect(ListeningPortFolderParser.parse("").isEmpty)
    }
}
