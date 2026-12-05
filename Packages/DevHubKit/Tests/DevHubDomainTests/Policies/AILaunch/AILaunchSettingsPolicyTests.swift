import Foundation
import Testing
@testable import DevHubDomain

@Suite struct AILaunchSettingsPolicyTests {
    @Test func withoutConfigTheBuiltInValuesHold() {
        let settings = AILaunchSettingsPolicy.settings(for: .buildErrors, layers: [], defaults: AILaunchDefaults())

        #expect(settings.isEnabled)
        #expect(settings.tool == .claude)
        #expect(settings.instruction == AILaunchTouchpoint.buildErrors.defaultInstruction)
        #expect(settings.instructionSource == .builtIn)
        #expect(settings.context == .full)
        #expect(settings.attach == [.issues, .buildLog])
        #expect(settings.commands == [.claude: AILaunchCommandPolicy.defaultClaudeCommand, .copilot: AILaunchCommandPolicy.defaultCopilotCommand])
        #expect(settings.remoteControl == false)
        #expect(settings.sessionNameTemplate == "{label} · {subject}")
        #expect(settings.keepDays == 14)
    }

    @Test func theNearestLayerWinsFieldByField() {
        let layers = [
            AILaunchFixture.layer(.global, ai: AIConfig(launch: AILaunchConfig(tool: .copilot, keepDays: 30), prompts: ["buildErrors": AILaunchPromptConfig(prompt: "Global text", label: "Repair")])),
            AILaunchFixture.layer(.project, ai: AIConfig(prompts: ["buildErrors": AILaunchPromptConfig(prompt: "Project text")])),
            AILaunchFixture.layer(.user, ai: AIConfig(launch: AILaunchConfig(remoteControl: true))),
        ]

        let settings = AILaunchSettingsPolicy.settings(for: .buildErrors, layers: layers, defaults: AILaunchDefaults())

        #expect(settings.instruction == "Project text")
        #expect(settings.instructionSource == .project)
        #expect(settings.label == "Repair")
        #expect(settings.tool == .copilot)
        #expect(settings.remoteControl)
        #expect(settings.keepDays == 30)
    }

    @Test func inOneLayerTheJSONPromptWinsOverTheFile() {
        let layers = [AILaunchFixture.layer(.project, ai: AIConfig(prompts: ["crash": AILaunchPromptConfig(prompt: "From JSON")]), files: ["crash": "From file"])]

        #expect(AILaunchSettingsPolicy.settings(for: .crash, layers: layers, defaults: AILaunchDefaults()).instruction == "From JSON")
    }

    @Test func aFileInANearerLayerWinsOverJSONInAFartherOne() {
        let layers = [
            AILaunchFixture.layer(.global, ai: AIConfig(prompts: ["crash": AILaunchPromptConfig(prompt: "Global JSON")])),
            AILaunchFixture.layer(.user, files: ["crash": "My file"]),
        ]

        let settings = AILaunchSettingsPolicy.settings(for: .crash, layers: layers, defaults: AILaunchDefaults())

        #expect(settings.instruction == "My file")
        #expect(settings.instructionSource == .user)
    }

    @Test func theToolComesFromThePromptThenTheLaunchThenSettingsThenClaude() {
        let prompt = [AILaunchFixture.layer(.project, ai: AIConfig(launch: AILaunchConfig(tool: .claude), prompts: ["ciJob": AILaunchPromptConfig(tool: .copilot)]))]
        let launch = [AILaunchFixture.layer(.project, ai: AIConfig(launch: AILaunchConfig(tool: .copilot)))]
        let copilot = AILaunchDefaults(tool: .copilot)

        #expect(AILaunchSettingsPolicy.settings(for: .ciJob, layers: prompt, defaults: AILaunchDefaults()).tool == .copilot)
        #expect(AILaunchSettingsPolicy.settings(for: .ciJob, layers: launch, defaults: AILaunchDefaults()).tool == .copilot)
        #expect(AILaunchSettingsPolicy.settings(for: .ciJob, layers: [], defaults: copilot).tool == .copilot)
        #expect(AILaunchSettingsPolicy.settings(for: .ciJob, layers: [], defaults: AILaunchDefaults()).tool == .claude)
        #expect(AILaunchSettingsPolicy.tool(choice: .claude, settings: AILaunchSettingsPolicy.settings(for: .ciJob, layers: [], defaults: copilot)) == .claude)
    }

    @Test func remoteControlOfTheConfigWinsOverSettings() {
        let off = [AILaunchFixture.layer(.project, ai: AIConfig(launch: AILaunchConfig(remoteControl: false)))]

        #expect(AILaunchSettingsPolicy.settings(for: .crash, layers: off, defaults: AILaunchDefaults(remoteControl: true)).remoteControl == false)
        #expect(AILaunchSettingsPolicy.settings(for: .crash, layers: [], defaults: AILaunchDefaults(remoteControl: true)).remoteControl)
    }

    @Test func theCommandsOfATouchpointReplaceTheCommandsOfTheTool() {
        let layers = [
            AILaunchFixture.layer(.global, ai: AIConfig(commands: ["claude": "claude {flags} --model x \"$(cat {prompt})\""])),
            AILaunchFixture.layer(.project, ai: AIConfig(prompts: ["ciJob": AILaunchPromptConfig(commands: ["copilot": "copilot {flags} --plan -i \"$(cat {prompt})\""])])),
        ]

        let settings = AILaunchSettingsPolicy.settings(for: .ciJob, layers: layers, defaults: AILaunchDefaults())

        #expect(settings.commands[.claude] == "claude {flags} --model x \"$(cat {prompt})\"")
        #expect(settings.commands[.copilot] == "copilot {flags} --plan -i \"$(cat {prompt})\"")
    }

    @Test func attachAndEnabledComeFromThePrompt() {
        let layers = [AILaunchFixture.layer(.project, ai: AIConfig(prompts: ["failedTests": AILaunchPromptConfig(attach: []), "networkRequest": AILaunchPromptConfig(enabled: false)]))]

        #expect(AILaunchSettingsPolicy.settings(for: .failedTests, layers: layers, defaults: AILaunchDefaults()).attach.isEmpty)
        #expect(AILaunchSettingsPolicy.settings(for: .networkRequest, layers: layers, defaults: AILaunchDefaults()).isEnabled == false)
    }

    @Test func theDefaultTicksLeaveOutArtifactsAndScreenshots() {
        #expect(AILaunchSettingsPolicy.settings(for: .ciJob, layers: [], defaults: AILaunchDefaults()).attach == [.jobLog, .failedTests, .links])
        #expect(AILaunchSettingsPolicy.settings(for: .crash, layers: [], defaults: AILaunchDefaults()).attach == [.crashReport, .appLog])
    }

    @Test func keepDaysIsAtLeastOne() {
        #expect(AILaunchSettingsPolicy.keepDays(layers: [AILaunchFixture.layer(.global, ai: AIConfig(launch: AILaunchConfig(keepDays: 0)))]) == 1)
    }
}
