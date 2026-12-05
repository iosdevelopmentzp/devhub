import Foundation
import Testing
@testable import DevHubData

@Suite struct AIActivityLineCompactorTests {
    @Test func aShortLineIsNotChanged() {
        let line = Data(AIActivityLineFixture.claudeToolCall.utf8)

        #expect(AIActivityLineCompactor.prepared(line) == line)
    }

    @Test func longStringsBecomeEmptyAndShortOnesStay() {
        let line = Data(#"{"a":"12345","b":"longer","c":["123456"]}"#.utf8)

        let compacted = AIActivityLineCompactor.compact(line, longest: 5)

        #expect(String(decoding: compacted, as: UTF8.self) == #"{"a":"12345","b":"","c":[""]}"#)
    }

    @Test func escapedQuotesStayInsideTheirString() throws {
        let line = Data(#"{"text":"say \"hi\" to all","id":"x1"}"#.utf8)

        let compacted = AIActivityLineCompactor.compact(line, longest: 4)
        let object = try #require(try JSONSerialization.jsonObject(with: compacted) as? [String: String])

        #expect(object == ["text": "", "id": "x1"])
    }

    @Test func aHugeLineBecomesSmallAndKeepsItsKeys() throws {
        let line = Data(AIActivityLineFixture.claudeHugeToolResult(bytes: 1_000_000).utf8)

        let prepared = AIActivityLineCompactor.prepared(line)
        let object = try #require(try JSONSerialization.jsonObject(with: prepared) as? [String: Any])

        #expect(prepared.count < 1_000)
        #expect(object["timestamp"] as? String == "2026-12-05T08:00:09.000Z")
        #expect(object["type"] as? String == "user")
    }

    @Test func aCutStringAtTheEndDoesNotCrash() {
        let line = Data(#"{"a":"unterminated"#.utf8)

        #expect(String(decoding: AIActivityLineCompactor.compact(line, longest: 3), as: UTF8.self) == #"{"a":"""#)
    }
}
