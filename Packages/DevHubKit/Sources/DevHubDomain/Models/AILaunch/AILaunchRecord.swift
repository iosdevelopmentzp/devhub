import Foundation

package struct AILaunchRecord: Identifiable, Codable, Hashable, Sendable {
    package var id: String
    package var projectPath: String
    package var touchpoint: AILaunchTouchpoint
    package var problemKey: String
    package var tool: AIProvider
    package var checkoutPath: String
    package var sessionID: String?
    package var sessionName: String
    package var startedAt: Date
    package var folder: String

    package init(
        id: String,
        projectPath: String,
        touchpoint: AILaunchTouchpoint,
        problemKey: String,
        tool: AIProvider,
        checkoutPath: String,
        sessionID: String?,
        sessionName: String,
        startedAt: Date,
        folder: String
    ) {
        self.id = id
        self.projectPath = projectPath
        self.touchpoint = touchpoint
        self.problemKey = problemKey
        self.tool = tool
        self.checkoutPath = checkoutPath
        self.sessionID = sessionID
        self.sessionName = sessionName
        self.startedAt = startedAt
        self.folder = folder
    }
}
