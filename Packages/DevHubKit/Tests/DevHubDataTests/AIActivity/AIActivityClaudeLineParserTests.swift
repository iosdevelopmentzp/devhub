import DevHubDomain
import Foundation
import Testing
@testable import DevHubData

@Suite struct AIActivityClaudeLineParserTests {
    private typealias Lines = AIActivityLineFixture

    @Test func aTextPromptStartsATurn() {
        #expect(records(Lines.claudePrompt) == [.prompt(at: date("08:00:00.000"))])
        #expect(records(Lines.claudePromptBlocks) == [.prompt(at: date("08:00:00.000"))])
    }

    @Test func aToolUseIsAToolCall() {
        #expect(records(Lines.claudeToolCall) == [.toolCall(id: "toolu_1", name: "Bash", at: date("08:00:05.000"))])
        #expect(records(Lines.claudeQuestion) == [.toolCall(id: "toolu_2", name: "AskUserQuestion", at: date("08:00:06.000"))])
    }

    @Test func aToolResultClosesTheCall() {
        #expect(records(Lines.claudeToolResult) == [.toolResult(id: "toolu_1", at: date("08:00:09.000"))])
    }

    @Test func anAnswerThatEndsTheTurnIsAReply() {
        #expect(records(Lines.claudeReply) == [.reply(at: date("08:01:14.000"))])
    }

    @Test func thinkingIsActivity() {
        #expect(records(Lines.claudeThinking) == [.activity(at: date("08:00:04.000"))])
    }

    @Test func turnDurationEndsTheTurnWithItsDuration() {
        #expect(records(Lines.claudeTurnDuration) == [.turnEnd(at: date("08:01:15.000"), duration: 75)])
        #expect(records(Lines.claudeStopHook) == [.activity(at: date("08:01:14.500"))])
    }

    @Test func anInterruptIsAnInterrupt() {
        #expect(records(Lines.claudeInterrupt) == [.interrupted(at: date("08:00:20.000"))])
    }

    @Test func metaLocalCommandSidechainAndAttachmentAreActivity() {
        #expect(records(Lines.claudeMeta) == [.activity(at: date("08:00:01.000"))])
        #expect(records(Lines.claudeLocalCommand) == [.activity(at: date("08:00:02.000"))])
        #expect(records(Lines.claudeSidechain) == [.activity(at: date("08:00:03.000"))])
        #expect(records(Lines.claudeAttachment) == [.activity(at: date("08:00:05.100"))])
    }

    @Test func metadataAnUnknownRecordAndALineWithoutTimeGiveNothing() {
        #expect(records(Lines.claudeTitle).isEmpty)
        #expect(records(Lines.claudeNewRecord).isEmpty)
        #expect(records(Lines.claudeWithoutTime).isEmpty)
    }

    @Test func aCutLineGivesNothing() {
        #expect(records(String(Lines.claudeToolCall.prefix(120))).isEmpty)
        #expect(records("").isEmpty)
    }

    @Test func aHugeToolResultIsReadWithoutItsText() {
        #expect(records(Lines.claudeHugeToolResult(bytes: 3_000_000)) == [.toolResult(id: "toolu_1", at: date("08:00:09.000"))])
    }

    private func records(_ line: String) -> [AIActivityRecord] {
        AIActivityClaudeLineParser.records(from: Data(line.utf8))
    }

    private func date(_ time: String) -> Date {
        ISO8601.date(from: "2026-12-05T\(time)Z")!
    }
}
