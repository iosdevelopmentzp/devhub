import Foundation

package enum AILaunchCommandPolicy {
    package static let defaultClaudeCommand = "claude {flags} \"$(cat {prompt})\""
    package static let defaultCopilotCommand = "copilot {flags} -i \"$(cat {prompt})\""
    package static let sessionNameLimit = 60

    package static func commands(_ ai: AIConfig?) -> [AIProvider: String] {
        [
            .claude: meaningful(ai?.commands?[AIProvider.claude.rawValue]) ?? meaningful(ai?.reviewCommand) ?? defaultClaudeCommand,
            .copilot: meaningful(ai?.commands?[AIProvider.copilot.rawValue]) ?? defaultCopilotCommand,
        ]
    }

    package static func passesFlags(_ template: String) -> Bool {
        template.contains("{flags}")
    }

    package static func flags(for tool: AIProvider, sessionName: String, sessionID: String, folder: String, remoteControl: Bool) -> [String] {
        switch tool {
        case .claude:
            var flags = ["--add-dir", folder.shellQuoted, "--name", sessionName.shellQuoted]
            if remoteControl {
                flags += ["--remote-control", sessionName.shellQuoted]
            }
            return flags + ["--session-id", sessionID.shellQuoted]
        case .copilot:
            return ["--add-dir", folder.shellQuoted]
        }
    }

    package static func command(template: String, promptPath: String, flags: [String]) -> String {
        let joined = flags.joined(separator: " ")
        var text = template
        if joined.isEmpty {
            text = text.replacingOccurrences(of: " {flags}", with: "").replacingOccurrences(of: "{flags} ", with: "").replacingOccurrences(of: "{flags}", with: "")
        } else {
            text = text.replacingOccurrences(of: "{flags}", with: joined)
        }
        return text.replacingOccurrences(of: "{prompt}", with: promptPath.shellQuoted)
    }

    package static func promptlessCommand(tool: AIProvider, flags: [String]) -> String {
        ([tool.executable] + flags).joined(separator: " ")
    }

    package static func sessionName(template: String, label: String, subject: String, values: [String: String]) -> String {
        let expanded = PlaceholderExpander.expand(template, values: values.merging(["label": label, "subject": subject]) { _, top in top }, encodesForURL: false)
        let single = expanded.split(whereSeparator: \.isNewline).joined(separator: " ")
        let trimmed = single.trimmingCharacters(in: CharacterSet(charactersIn: " ·-|:").union(.whitespaces))
        let name = trimmed.isEmpty ? label : trimmed
        guard name.count > sessionNameLimit else { return name }
        return String(name.prefix(sessionNameLimit)).trimmingCharacters(in: .whitespaces)
    }

    private static func meaningful(_ value: String?) -> String? {
        guard let trimmed = value?.trimmed, trimmed.isEmpty == false else { return nil }
        return trimmed
    }
}
