import Foundation
import Testing
@testable import DevHubDomain

@Suite struct AITextCommandPolicyTests {
    @Test func defaultsRunEachToolOnceWithTheirQuietFlags() {
        let commands = AITextCommandPolicy.commands(nil)

        #expect(commands[.claude] == "claude -p \"$(cat {prompt})\" --output-format text --setting-sources project,local --no-session-persistence")
        #expect(commands[.copilot] == "copilot -p \"$(cat {prompt})\" -s --no-ask-user --no-color --stream off")
    }

    @Test(arguments: [
        (AITextPlace.commitMessage, false),
        (AITextPlace.newRequest, false),
        (AITextPlace.explain, false),
    ])
    func everyPlaceHasItsDefault(place: AITextPlace, fullContext: Bool) {
        #expect(AITextCommandPolicy.usesFullContextByDefault(place) == fullContext)
    }

    @Test func everyPlaceIsPinned() {
        #expect(AITextPlace.allCases == [.commitMessage, .newRequest, .explain])
    }

    @Test func theCleanRunKeepsTheDefault() {
        #expect(AITextCommandPolicy.command(AITextCommandPolicy.defaultClaudeCommand, fullContext: false) == AITextCommandPolicy.defaultClaudeCommand)
    }

    @Test func fullContextRunsTheOldCommand() {
        let command = AITextCommandPolicy.command(AITextCommandPolicy.defaultClaudeCommand, fullContext: true)

        #expect(command == "claude -p \"$(cat {prompt})\" --output-format text")
    }

    @Test func aConfigCommandAndTheCopilotCommandStayAsTheyAre() {
        let configured = "claude -p \"$(cat {prompt})\" --model sonnet"

        for fullContext in [false, true] {
            #expect(AITextCommandPolicy.command(configured, fullContext: fullContext) == configured)
            #expect(AITextCommandPolicy.command(AITextCommandPolicy.defaultCopilotCommand, fullContext: fullContext) == AITextCommandPolicy.defaultCopilotCommand)
        }
    }

    @Test func aRefusedFlagOfClaudeGetsAHint() {
        let lines = ["error: unknown option '--setting-sources'"]

        #expect(AITextCommandPolicy.failureHint(tool: "claude", lines: lines)?.contains("Update Claude Code") == true)
        #expect(AITextCommandPolicy.failureHint(tool: "copilot", lines: lines) == nil)
        #expect(AITextCommandPolicy.failureHint(tool: "claude", lines: ["Error: Access denied"]) == nil)
    }

    @Test func configWinsAndBlankValuesKeepTheDefault() {
        let commands = AITextCommandPolicy.commands(AIConfig(textCommands: ["claude": "claude -p \"$(cat {prompt})\" --model sonnet", "copilot": "  "]))

        #expect(commands[.claude] == "claude -p \"$(cat {prompt})\" --model sonnet")
        #expect(commands[.copilot] == AITextCommandPolicy.defaultCopilotCommand)
    }

    @Test func theScriptExecsTheCommandWithTheQuotedPromptPath() {
        let script = AITextCommandPolicy.script(template: "claude -p \"$(cat {prompt})\"", promptPath: "/tmp/a b.md")

        #expect(script == "exec claude -p \"$(cat '/tmp/a b.md')\"")
    }

    @Test func theToolIsTheFirstWord() {
        #expect(AITextCommandPolicy.tool(of: "copilot -p x") == "copilot")
        #expect(AITextCommandPolicy.tool(of: "claude") == "claude")
    }

    @Test func gitSettingsCarryTheTextCommands() {
        let settings = GitSettingsPolicy.settings(for: ProjectConfig(ai: AIConfig(textCommands: ["copilot": "copilot -p \"$(cat {prompt})\""])))

        #expect(settings.pullRequests.aiTextCommands[.copilot] == "copilot -p \"$(cat {prompt})\"")
        #expect(settings.pullRequests.aiTextCommands[.claude] == AITextCommandPolicy.defaultClaudeCommand)
    }
}
