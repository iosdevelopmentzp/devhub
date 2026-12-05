import Foundation
import Testing
@testable import DevHubDomain

@Suite struct AILaunchCommandPolicyTests {
    @Test func claudeFlagsEndWithTheSessionIDSoThePromptIsNotTakenAsAFolder() {
        let flags = AILaunchCommandPolicy.flags(for: .claude, sessionName: "Fix build · main", sessionID: "abc", folder: "/s/one", remoteControl: false)

        #expect(flags == ["--add-dir", "'/s/one'", "--name", "'Fix build · main'", "--session-id", "'abc'"])
    }

    @Test func remoteControlAddsItsFlagWithTheSessionName() {
        let flags = AILaunchCommandPolicy.flags(for: .claude, sessionName: "Fix", sessionID: "abc", folder: "/s", remoteControl: true)

        #expect(flags == ["--add-dir", "'/s'", "--name", "'Fix'", "--remote-control", "'Fix'", "--session-id", "'abc'"])
    }

    @Test func copilotGetsOnlyTheSessionFolder() {
        #expect(AILaunchCommandPolicy.flags(for: .copilot, sessionName: "Fix", sessionID: "abc", folder: "/s", remoteControl: true) == ["--add-dir", "'/s'"])
    }

    @Test func theDefaultCommandPutsTheFlagsBeforeThePrompt() {
        let flags = AILaunchCommandPolicy.flags(for: .claude, sessionName: "Fix", sessionID: "abc", folder: "/s", remoteControl: false)

        let command = AILaunchCommandPolicy.command(template: AILaunchCommandPolicy.defaultClaudeCommand, promptPath: "/s/prompt.md", flags: flags)

        #expect(command == #"claude --add-dir '/s' --name 'Fix' --session-id 'abc' "$(cat '/s/prompt.md')""#)
    }

    @Test func copilotKeepsItsInteractiveFlagAfterTheFolder() {
        let command = AILaunchCommandPolicy.command(template: AILaunchCommandPolicy.defaultCopilotCommand, promptPath: "/s/prompt.md", flags: ["--add-dir", "'/s'"])

        #expect(command == #"copilot --add-dir '/s' -i "$(cat '/s/prompt.md')""#)
    }

    @Test func aCommandWithoutFlagsKeepsWorking() {
        let template = #"claude "$(cat {prompt})""#

        #expect(AILaunchCommandPolicy.passesFlags(template) == false)
        #expect(AILaunchCommandPolicy.command(template: template, promptPath: "/p.md", flags: []) == #"claude "$(cat '/p.md')""#)
        #expect(AILaunchCommandPolicy.command(template: AILaunchCommandPolicy.defaultClaudeCommand, promptPath: "/p.md", flags: []) == #"claude "$(cat '/p.md')""#)
    }

    @Test func theCommandsMapWinsOverTheOldReviewCommand() {
        let both = AIConfig(reviewCommand: "old {prompt}", commands: ["claude": "new {prompt}", "copilot": "cop {prompt}", "other": "x"])
        let blank = AIConfig(reviewCommand: " ", commands: ["copilot": " "])

        #expect(AILaunchCommandPolicy.commands(both) == [.claude: "new {prompt}", .copilot: "cop {prompt}"])
        #expect(AILaunchCommandPolicy.commands(blank) == [.claude: AILaunchCommandPolicy.defaultClaudeCommand, .copilot: AILaunchCommandPolicy.defaultCopilotCommand])
        #expect(AILaunchCommandPolicy.commands(AIConfig(reviewCommand: "old {prompt}"))[.claude] == "old {prompt}")
    }

    @Test func theSessionNameFollowsTheTemplateAndStopsAtSixtyCharacters() {
        #expect(AILaunchCommandPolicy.sessionName(template: "{label} · {subject}", label: "Fix build", subject: "feature/ABC-123-short-title", values: [:]) == "Fix build · feature/ABC-123-short-title")
        #expect(AILaunchCommandPolicy.sessionName(template: "{label} · {subject}", label: "Fix crash", subject: "", values: [:]) == "Fix crash")
        #expect(AILaunchCommandPolicy.sessionName(template: "{scheme}: {label}", label: "Fix", subject: "x", values: ["scheme": "App"]) == "App: Fix")
        let long = AILaunchCommandPolicy.sessionName(template: "{label} · {subject}", label: "Fix build", subject: String(repeating: "b", count: 80), values: [:])
        #expect(long.count == 60)
    }
}
