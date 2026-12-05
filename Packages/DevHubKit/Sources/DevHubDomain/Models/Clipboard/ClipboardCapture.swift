import Foundation

package struct ClipboardCapture: Sendable {
    package let types: [String]
    package let sourceApp: ClipboardSourceApp?
    package let payload: ClipboardPayload
    package let looksSecret: Bool
    package let capturedAt: Date

    package init(types: [String], sourceApp: ClipboardSourceApp?, payload: ClipboardPayload, looksSecret: Bool, capturedAt: Date) {
        self.types = types
        self.sourceApp = sourceApp
        self.payload = payload
        self.looksSecret = looksSecret
        self.capturedAt = capturedAt
    }
}
