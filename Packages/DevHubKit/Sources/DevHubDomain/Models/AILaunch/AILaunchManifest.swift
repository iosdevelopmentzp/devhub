import Foundation

package struct AILaunchManifest: Codable, Hashable, Sendable {
    package struct Item: Codable, Hashable, Sendable {
        package var name: String
        package var kind: AIAttachmentKind
        package var how: String
        package var source: String?

        package init(name: String, kind: AIAttachmentKind, how: String, source: String?) {
            self.name = name
            self.kind = kind
            self.how = how
            self.source = source
        }
    }

    package var touchpoint: AILaunchTouchpoint
    package var tool: AIProvider
    package var checkout: String
    package var sessionName: String
    package var sessionID: String?
    package var startedAt: Date
    package var attachments: [Item]

    package init(touchpoint: AILaunchTouchpoint, tool: AIProvider, checkout: String, sessionName: String, sessionID: String?, startedAt: Date, attachments: [Item]) {
        self.touchpoint = touchpoint
        self.tool = tool
        self.checkout = checkout
        self.sessionName = sessionName
        self.sessionID = sessionID
        self.startedAt = startedAt
        self.attachments = attachments
    }
}
