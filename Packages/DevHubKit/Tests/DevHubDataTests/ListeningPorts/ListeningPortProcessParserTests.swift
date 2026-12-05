import DevHubDomain
import Foundation
import Testing
@testable import DevHubData

@Suite struct ListeningPortProcessParserTests {
    private let utc = TimeZone(identifier: "UTC")!

    @Test func everyLineGivesTheStartTimeAndTheCommand() throws {
        let entries = ListeningPortProcessParser.parse(ListeningPortFixture.ps, timeZone: utc)

        let node = try #require(entries[4312])
        #expect(node.command == "/opt/homebrew/bin/node  server.js --port 3000")
        #expect(node.startTime == Date(timeIntervalSince1970: 1_796_288_707))
        #expect(entries.count == 3)
    }

    @Test func aCommandWithSpacesStaysWhole() {
        let entries = ListeningPortProcessParser.parse(ListeningPortFixture.ps, timeZone: utc)

        #expect(entries[5021]?.command == "/Applications/Example App.app/Contents/MacOS/Example App Helper")
    }

    @Test func theTimeZoneIsApplied() {
        let berlin = TimeZone(identifier: "Europe/Berlin")!

        let local = ListeningPortProcessParser.parse(ListeningPortFixture.ps, timeZone: berlin)[4312]?.startTime
        let universal = ListeningPortProcessParser.parse(ListeningPortFixture.ps, timeZone: utc)[4312]?.startTime

        #expect(local == universal?.addingTimeInterval(-3600))
    }

    @Test func brokenLinesAreSkipped() {
        #expect(ListeningPortProcessParser.parse("", timeZone: utc).isEmpty)
        #expect(ListeningPortProcessParser.parse("abc Sun Nov 29 13:52:14 2026 /bin/x\n12 Sun Nov\n", timeZone: utc).isEmpty)
    }
}
