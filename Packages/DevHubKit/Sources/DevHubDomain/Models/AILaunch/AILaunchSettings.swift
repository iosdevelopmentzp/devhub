import Foundation

package struct AILaunchSettings: Hashable, Sendable {
    package var isEnabled: Bool
    package var label: String?
    package var tool: AIProvider
    package var instruction: String
    package var instructionSource: AILaunchPromptSource
    package var context: AILaunchPromptContext
    package var attach: Set<AIAttachmentKind>
    package var commands: [AIProvider: String]
    package var remoteControl: Bool
    package var sessionNameTemplate: String
    package var keepDays: Int

    package init(
        isEnabled: Bool,
        label: String?,
        tool: AIProvider,
        instruction: String,
        instructionSource: AILaunchPromptSource,
        context: AILaunchPromptContext,
        attach: Set<AIAttachmentKind>,
        commands: [AIProvider: String],
        remoteControl: Bool,
        sessionNameTemplate: String,
        keepDays: Int
    ) {
        self.isEnabled = isEnabled
        self.label = label
        self.tool = tool
        self.instruction = instruction
        self.instructionSource = instructionSource
        self.context = context
        self.attach = attach
        self.commands = commands
        self.remoteControl = remoteControl
        self.sessionNameTemplate = sessionNameTemplate
        self.keepDays = keepDays
    }
}
