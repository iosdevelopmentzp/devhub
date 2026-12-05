import Foundation

package enum AITextCommandPolicy {
    package static let fullContextClaudeCommand = "claude -p \"$(cat {prompt})\" --output-format text"
    package static let defaultClaudeCommand = fullContextClaudeCommand + " --setting-sources project,local --no-session-persistence"
    package static let defaultCopilotCommand = "copilot -p \"$(cat {prompt})\" -s --no-ask-user --no-color --stream off"
    static let refusedFlagMarker = "unknown option"

    package static func commands(_ ai: AIConfig?) -> [AIProvider: String] {
        [
            .claude: meaningful(ai?.textCommands?[AIProvider.claude.rawValue]) ?? defaultClaudeCommand,
            .copilot: meaningful(ai?.textCommands?[AIProvider.copilot.rawValue]) ?? defaultCopilotCommand,
        ]
    }

    package static func usesFullContextByDefault(_ place: AITextPlace) -> Bool {
        switch place {
        case .commitMessage, .newRequest, .explain:
            false
        }
    }

    package static func command(_ resolved: String, fullContext: Bool) -> String {
        guard fullContext, resolved == defaultClaudeCommand else { return resolved }
        return fullContextClaudeCommand
    }

    package static func script(template: String, promptPath: String) -> String {
        "exec " + ReviewPromptBuilder.command(promptPath: promptPath, template: template)
    }

    package static func tool(of template: String) -> String {
        template.split(separator: " ").first.map(String.init) ?? template
    }

    package static func failureHint(tool: String, lines: [String]) -> String? {
        guard tool == "claude", lines.contains(where: { $0.localizedCaseInsensitiveContains(refusedFlagMarker) }) else { return nil }
        return "This version of Claude Code does not know a flag of the clean run. Update Claude Code, or turn on \"Full context\" for this place in Settings → AI usage."
    }

    private static func meaningful(_ value: String?) -> String? {
        guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines), trimmed.isEmpty == false else { return nil }
        return trimmed
    }
}
