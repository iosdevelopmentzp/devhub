import Foundation

package struct AILaunchConfig: Codable, Hashable, Sendable {
    package var tool: AIProvider? = nil
    package var remoteControl: Bool? = nil
    package var sessionName: String? = nil
    package var keepDays: Int? = nil

    package init(tool: AIProvider? = nil, remoteControl: Bool? = nil, sessionName: String? = nil, keepDays: Int? = nil) {
        self.tool = tool
        self.remoteControl = remoteControl
        self.sessionName = sessionName
        self.keepDays = keepDays
    }
}
