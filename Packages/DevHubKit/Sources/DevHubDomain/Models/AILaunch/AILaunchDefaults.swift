import Foundation

package struct AILaunchDefaults: Codable, Hashable, Sendable {
    package var tool: AIProvider? = nil
    package var remoteControl = false
    package var checksFirst = false

    package init(tool: AIProvider? = nil, remoteControl: Bool = false, checksFirst: Bool = false) {
        self.tool = tool
        self.remoteControl = remoteControl
        self.checksFirst = checksFirst
    }
}
