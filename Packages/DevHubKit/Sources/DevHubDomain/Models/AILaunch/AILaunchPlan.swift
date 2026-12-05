import Foundation

package struct AILaunchPlan: Hashable, Sendable {
    package var request: AILaunchRequest
    package var projectPath: String
    package var tool: AIProvider
    package var commandTemplate: String
    package var instruction: String
    package var context: AILaunchPromptContext
    package var attachments: [AIAttachment]
    package var omittedFacts: Set<AIAttachmentKind>
    package var remoteControl: Bool
    package var sessionName: String
    package var sessionID: String
    package var terminalApp: String
    package var folderName: String
    package var startedAt: Date

    package init(
        request: AILaunchRequest,
        projectPath: String,
        tool: AIProvider,
        commandTemplate: String,
        instruction: String,
        context: AILaunchPromptContext,
        attachments: [AIAttachment],
        omittedFacts: Set<AIAttachmentKind>,
        remoteControl: Bool,
        sessionName: String,
        sessionID: String,
        terminalApp: String,
        folderName: String,
        startedAt: Date
    ) {
        self.request = request
        self.projectPath = projectPath
        self.tool = tool
        self.commandTemplate = commandTemplate
        self.instruction = instruction
        self.context = context
        self.attachments = attachments
        self.omittedFacts = omittedFacts
        self.remoteControl = remoteControl
        self.sessionName = sessionName
        self.sessionID = sessionID
        self.terminalApp = terminalApp
        self.folderName = folderName
        self.startedAt = startedAt
    }

    package var passesFlags: Bool {
        AILaunchCommandPolicy.passesFlags(commandTemplate)
    }
}
