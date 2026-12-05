import Foundation

package enum AILaunchSettingsPolicy {
    package static let defaultSessionName = "{label} · {subject}"
    package static let defaultKeepDays = 14

    package static func settings(for touchpoint: AILaunchTouchpoint, layers: [AILaunchLayerConfig], defaults: AILaunchDefaults) -> AILaunchSettings {
        let nearest = layers.sorted { $0.layer.rank < $1.layer.rank }
        let prompts = nearest.map { $0.ai?.prompts?[touchpoint.rawValue] }
        let launches = nearest.compactMap { $0.ai?.launch }
        let instruction = instruction(for: touchpoint, layers: nearest)
        let promptTool = prompts.lazy.compactMap { $0?.tool }.first
        let launchTool = launches.lazy.compactMap(\.tool).first
        let attach = prompts.lazy.compactMap { $0?.attach }.first.map(Set.init) ?? Set(touchpoint.attachmentKinds.filter(\.isOnByDefault))
        return AILaunchSettings(
            isEnabled: prompts.lazy.compactMap { $0?.enabled }.first ?? true,
            label: prompts.lazy.compactMap { meaningful($0?.label) }.first,
            tool: promptTool ?? launchTool ?? defaults.tool ?? .claude,
            instruction: instruction.text,
            instructionSource: instruction.source,
            context: prompts.lazy.compactMap { $0?.context }.first ?? .full,
            attach: attach,
            commands: commands(prompts: prompts, layers: nearest),
            remoteControl: launches.lazy.compactMap(\.remoteControl).first ?? defaults.remoteControl,
            sessionNameTemplate: launches.lazy.compactMap { meaningful($0.sessionName) }.first ?? defaultSessionName,
            keepDays: keepDays(layers: layers)
        )
    }

    package static func keepDays(layers: [AILaunchLayerConfig]) -> Int {
        let nearest = layers.sorted { $0.layer.rank < $1.layer.rank }
        let days = nearest.lazy.compactMap { $0.ai?.launch?.keepDays }.first ?? defaultKeepDays
        return max(days, 1)
    }

    package static func tool(choice: AIProvider?, settings: AILaunchSettings) -> AIProvider {
        choice ?? settings.tool
    }

    private static func instruction(for touchpoint: AILaunchTouchpoint, layers: [AILaunchLayerConfig]) -> (text: String, source: AILaunchPromptSource) {
        for layer in layers {
            if let text = meaningful(layer.ai?.prompts?[touchpoint.rawValue]?.prompt) {
                return (text, AILaunchPromptSource(layer.layer))
            }
            if let text = meaningful(layer.promptFiles[touchpoint.rawValue]) {
                return (text, AILaunchPromptSource(layer.layer))
            }
        }
        return (touchpoint.defaultInstruction, .builtIn)
    }

    private static func commands(prompts: [AILaunchPromptConfig?], layers: [AILaunchLayerConfig]) -> [AIProvider: String] {
        var merged: [String: String] = [:]
        var reviewCommand: String?
        for layer in layers.reversed() {
            merged.merge(layer.ai?.commands ?? [:]) { _, top in top }
            reviewCommand = meaningful(layer.ai?.reviewCommand) ?? reviewCommand
        }
        var result = AILaunchCommandPolicy.commands(AIConfig(reviewCommand: reviewCommand, commands: merged))
        for tool in AIProvider.allCases {
            if let command = prompts.lazy.compactMap({ meaningful($0?.commands?[tool.rawValue]) }).first {
                result[tool] = command
            }
        }
        return result
    }

    private static func meaningful(_ value: String?) -> String? {
        guard let trimmed = value?.trimmed, trimmed.isEmpty == false else { return nil }
        return trimmed
    }
}
