import DevHubDomain
import Foundation
import Testing
@testable import DevHubData

@Suite struct AIActivityCopilotLineParserTests {
    private typealias Lines = AIActivityLineFixture

    @Test func theEventsOfATurnBecomeRecords() {
        #expect(records(Lines.copilotPrompt) == [.prompt(at: date("08:00:00.000"))])
        #expect(records(Lines.copilotTurnStart) == [.activity(at: date("08:00:01.000"))])
        #expect(records(Lines.copilotToolMessage) == [.activity(at: date("08:00:02.000"))])
        #expect(records(Lines.copilotToolStart) == [.toolCall(id: "c1", name: "bash", at: date("08:00:02.100"))])
        #expect(records(Lines.copilotToolDone) == [.toolResult(id: "c1", at: date("08:00:06.000"))])
        #expect(records(Lines.copilotStepEnd) == [.stepEnd(at: date("08:00:06.100"))])
        #expect(records(Lines.copilotReply) == [.reply(at: date("08:01:10.000"))])
    }

    @Test func aPermissionIsAskedAndAnswered() {
        #expect(records(Lines.copilotPermission) == [.permissionRequested(id: "r1", at: date("08:00:02.200"))])
        #expect(records(Lines.copilotPermissionDone) == [.permissionAnswered(id: "r1", at: date("08:00:05.000"))])
    }

    @Test func abortShutdownAndResume() {
        #expect(records(Lines.copilotAbort) == [.interrupted(at: date("08:00:30.000"))])
        #expect(records(Lines.copilotShutdown) == [.shutdown(at: date("08:02:00.000"))])
        #expect(records(Lines.copilotResume) == [.sessionStart(at: date("09:00:00.000"))])
    }

    @Test func anEventThatIsNotNeededIsSkippedBeforeTheParse() {
        #expect(AIActivityCopilotLineParser.eventName(in: Data(Lines.copilotModelCall.utf8)) == "model.turn_started")
        #expect(records(Lines.copilotModelCall).isEmpty)
    }

    @Test func aLineOfAnotherShapeOrACutLineGivesNothing() {
        #expect(records(#"{"data":{},"type":"user.message"}"#).isEmpty)
        #expect(records(String(Lines.copilotToolStart.prefix(60))).isEmpty)
        #expect(records("").isEmpty)
    }

    @Test func aHugeToolResultIsReadWithoutItsText() {
        #expect(records(Lines.copilotHugeToolDone(bytes: 3_000_000)) == [.toolResult(id: "c1", at: date("08:00:06.000"))])
    }

    private func records(_ line: String) -> [AIActivityRecord] {
        AIActivityCopilotLineParser.records(from: Data(line.utf8))
    }

    private func date(_ time: String) -> Date {
        ISO8601.date(from: "2026-12-05T\(time)Z")!
    }
}
