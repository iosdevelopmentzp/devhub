import Foundation
import Testing
@testable import DevHubDomain

@Suite struct AIConfigDecodingTests {
    @Test func launchAndPromptsDecodeAndAStringIsAPrompt() throws {
        let object: [String: Any] = ["ai": [
            "commands": ["claude": "claude {flags} \"$(cat {prompt})\""],
            "launch": ["tool": "copilot", "remoteControl": true, "sessionName": "{label}", "keepDays": 7],
            "prompts": [
                "buildErrors": "Make the build pass.",
                "ciJob": ["label": "Triage", "tool": "claude", "prompt": "Why did {job} fail?", "context": "none", "attach": ["jobLog", "failedTests"], "commands": ["claude": "claude {flags} --permission-mode plan \"$(cat {prompt})\""]],
                "networkRequest": ["enabled": false],
            ],
        ]]

        let ai = try #require(try ConfigDecoding.decode(ProjectConfig.self, from: object).ai)

        #expect(ai.launch == AILaunchConfig(tool: .copilot, remoteControl: true, sessionName: "{label}", keepDays: 7))
        #expect(ai.prompts?["buildErrors"] == AILaunchPromptConfig(prompt: "Make the build pass."))
        #expect(ai.prompts?["ciJob"] == AILaunchPromptConfig(prompt: "Why did {job} fail?", context: AILaunchPromptContext.none, label: "Triage", tool: .claude, attach: [.jobLog, .failedTests], commands: ["claude": "claude {flags} --permission-mode plan \"$(cat {prompt})\""]))
        #expect(ai.prompts?["networkRequest"]?.enabled == false)
    }

    @Test func anUnknownAttachmentNameIsAnErrorWithItsPath() {
        let object: [String: Any] = ["ai": ["prompts": ["ciJob": ["attach": ["video"]]]]]

        #expect(throws: ConfigError.self) {
            try ConfigDecoding.decode(ProjectConfig.self, from: object)
        }
    }

    @Test func anAIRunDecodesWithAnOptionalTool() throws {
        let plain = try ConfigDecoding.decode(ActionRun.self, from: ["ai": "Read {pr_url}."])
        let withTool = try ConfigDecoding.decode(ActionRun.self, from: ["ai": "Read {pr_url}.", "tool": "copilot"])

        #expect(plain == .ai("Read {pr_url}.", tool: nil))
        #expect(withTool == .ai("Read {pr_url}.", tool: .copilot))
    }

    @Test func theGlobalAIFileAndThePromptFilesReachTheLayers() {
        var global = ConfigFixture.layer(.global)
        global.aiFile = ConfigFile(name: "ai.json", text: #"{ "launch": { "tool": "copilot" }, "commands": { "claude": "claude {flags} --x \"$(cat {prompt})\"" } }"#)
        global.aiPromptFiles = [ConfigFile(name: "ai/crash.md", text: "  Find the crash.\n"), ConfigFile(name: "ai/empty.md", text: " ")]
        let project = ConfigFixture.layer(.project, project: #"{ "ai": { "launch": { "remoteControl": true } } }"#)

        let resolved = ConfigMergePolicy.resolve([global, project])

        #expect(resolved.issues.isEmpty)
        #expect(resolved.project.ai?.launch == AILaunchConfig(tool: .copilot, remoteControl: true))
        #expect(resolved.project.ai?.commands?["claude"] == #"claude {flags} --x "$(cat {prompt})""#)
        #expect(resolved.aiLayers.map(\.layer) == [.global, .project])
        #expect(resolved.aiLayers[0].promptFiles == ["crash": "Find the crash."])
        #expect(resolved.aiLayers[0].ai?.launch?.tool == .copilot)
        #expect(resolved.aiLayers[1].ai?.launch?.remoteControl == true)
    }

    @Test func aBrokenAIFileIsOneIssue() {
        var global = ConfigFixture.layer(.global)
        global.aiFile = ConfigFile(name: "ai.json", text: "[1]")

        let resolved = ConfigMergePolicy.resolve([global])

        #expect(resolved.issues.map(\.fileName) == ["ai.json"])
    }
}
