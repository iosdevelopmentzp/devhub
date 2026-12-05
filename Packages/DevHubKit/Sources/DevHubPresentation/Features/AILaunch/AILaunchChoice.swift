import Foundation
import DevHubDomain

struct AILaunchChoice: Equatable {
    var tool: AIProvider?
    var instruction: String?
    var context: AILaunchPromptContext?
    var attachmentIDs: Set<String>?
    var remoteControl: Bool?
    var sessionName: String?

    init(
        tool: AIProvider? = nil,
        instruction: String? = nil,
        context: AILaunchPromptContext? = nil,
        attachmentIDs: Set<String>? = nil,
        remoteControl: Bool? = nil,
        sessionName: String? = nil
    ) {
        self.tool = tool
        self.instruction = instruction
        self.context = context
        self.attachmentIDs = attachmentIDs
        self.remoteControl = remoteControl
        self.sessionName = sessionName
    }
}
