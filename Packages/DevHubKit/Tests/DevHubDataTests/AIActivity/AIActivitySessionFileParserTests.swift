import DevHubDomain
import Foundation
import Testing
@testable import DevHubData

@Suite struct AIActivitySessionFileParserTests {
    private typealias Lines = AIActivityLineFixture
    private let utc = TimeZone(identifier: "UTC")!

    @Test func readsTheSessionFile() throws {
        let file = try #require(parse(Lines.sessionFile))

        #expect(file.processID == 4242)
        #expect(file.sessionID == "3f6c2a1e-8b4d-4c7a-9e2f-1a5b7c9d0e21")
        #expect(file.folder == "/Users/alex/Projects/example-app")
        #expect(file.name == "ABC-123 short title")
        #expect(file.isOneShot == false)
        #expect(file.report == AIActivityReport(status: .waiting, waitingFor: "permission prompt", changedAt: Date(timeIntervalSince1970: 1_796_461_275)))
        #expect(file.updatedAt == Date(timeIntervalSince1970: 1_796_461_275.685))
        #expect(file.processStart == ISO8601.date(from: "2026-12-05T07:59:46Z"))
    }

    @Test func aFileWithoutStatusHasNoReport() throws {
        let file = try #require(parse(Lines.sessionFileWithoutStatus))

        #expect(file.report == nil)
        #expect(file.name == nil)
        #expect(file.isOneShot == false)
    }

    @Test func aRunOfTheSDKIsAOneShotRun() throws {
        #expect(try #require(parse(Lines.sessionFileOneShot)).isOneShot)
        #expect(try #require(parse(#"{"pid":1,"sessionId":"a","cwd":"/a","kind":"print"}"#)).isOneShot)
    }

    @Test(arguments: [("busy", AIActivityReport.Status.busy), ("idle", .idle), ("shell", .background), ("waiting", .waiting), ("napping", .unrecognized("napping"))])
    func theStatusIsMapped(text: String, expected: AIActivityReport.Status) throws {
        let file = try #require(parse(#"{"pid":1,"sessionId":"a","cwd":"/a","status":"\#(text)"}"#))

        #expect(file.report?.status == expected)
    }

    @Test func aFileWithoutTheProcessOrBrokenJSONIsSkipped() {
        #expect(parse(Lines.sessionFileWithoutPid) == nil)
        #expect(parse("{") == nil)
        #expect(parse(#"{"pid":0,"sessionId":"a","cwd":"/a"}"#) == nil)
    }

    @Test func theStartOfTheProcessTakesTheTimeZone() {
        let plusTwo = TimeZone(secondsFromGMT: 2 * 3600)!

        #expect(AIActivitySessionFileParser.processStart("Sat Dec  5 07:59:46 2026", timeZone: plusTwo) == ISO8601.date(from: "2026-12-05T05:59:46Z"))
        #expect(AIActivitySessionFileParser.processStart("Tue Dec 15 17:42:24 2026", timeZone: utc) == ISO8601.date(from: "2026-12-15T17:42:24Z"))
        #expect(AIActivitySessionFileParser.processStart("yesterday", timeZone: utc) == nil)
    }

    private func parse(_ text: String) -> AIActivitySessionFile? {
        AIActivitySessionFileParser.parse(Data(text.utf8), timeZone: utc)
    }
}
