import Foundation

package struct AILaunchPromptConfig: Codable, Hashable, Sendable {
    package var prompt: String? = nil
    package var context: AILaunchPromptContext? = nil
    package var label: String? = nil
    package var tool: AIProvider? = nil
    package var attach: [AIAttachmentKind]? = nil
    package var commands: [String: String]? = nil
    package var enabled: Bool? = nil

    private enum CodingKeys: String, CodingKey {
        case prompt, context, label, tool, attach, commands, enabled
    }

    package init(
        prompt: String? = nil,
        context: AILaunchPromptContext? = nil,
        label: String? = nil,
        tool: AIProvider? = nil,
        attach: [AIAttachmentKind]? = nil,
        commands: [String: String]? = nil,
        enabled: Bool? = nil
    ) {
        self.prompt = prompt
        self.context = context
        self.label = label
        self.tool = tool
        self.attach = attach
        self.commands = commands
        self.enabled = enabled
    }

    package init(from decoder: any Decoder) throws {
        if let text = try? decoder.singleValueContainer().decode(String.self) {
            self.init(prompt: text)
            return
        }
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            prompt: try container.decodeIfPresent(String.self, forKey: .prompt),
            context: try container.decodeIfPresent(AILaunchPromptContext.self, forKey: .context),
            label: try container.decodeIfPresent(String.self, forKey: .label),
            tool: try container.decodeIfPresent(AIProvider.self, forKey: .tool),
            attach: try container.decodeIfPresent([AIAttachmentKind].self, forKey: .attach),
            commands: try container.decodeIfPresent([String: String].self, forKey: .commands),
            enabled: try container.decodeIfPresent(Bool.self, forKey: .enabled)
        )
    }
}
