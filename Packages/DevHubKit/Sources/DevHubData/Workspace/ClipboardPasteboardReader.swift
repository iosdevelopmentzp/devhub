import AppKit
import Foundation
import DevHubDomain

enum ClipboardPasteboardReader {
    static func capture(from pasteboard: NSPasteboard, sourceApp: ClipboardSourceApp?, ignoring appIDs: Set<String>, textLimit: Int, now: Date) -> ClipboardCapture {
        let types = pasteboard.types?.map(\.rawValue) ?? []
        guard ClipboardCapturePolicy.isMarked(types) == false, ClipboardCapturePolicy.isIgnored(sourceApp, ignoring: appIDs) == false else {
            return ClipboardCapture(types: types, sourceApp: sourceApp, payload: .notRead, looksSecret: false, capturedAt: now)
        }
        let payload = payload(from: pasteboard, types: Set(types))
        return ClipboardCapture(types: types, sourceApp: sourceApp, payload: payload, looksSecret: looksSecret(payload, textLimit: textLimit), capturedAt: now)
    }

    private static func payload(from pasteboard: NSPasteboard, types: Set<String>) -> ClipboardPayload {
        if types.contains(NSPasteboard.PasteboardType.fileURL.rawValue),
           let urls = pasteboard.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL],
           urls.isEmpty == false {
            return .text(urls.map(\.path).joined(separator: "\n"))
        }
        if let text = pasteboard.string(forType: .string) {
            return .text(text)
        }
        if let data = pasteboard.data(forType: .png) ?? pasteboard.data(forType: .tiff) {
            return .image(data)
        }
        return .empty
    }

    private static func looksSecret(_ payload: ClipboardPayload, textLimit: Int) -> Bool {
        guard case .text(let text) = payload, text.utf8.count <= textLimit else { return false }
        return LogRedactor.redact(text) != text
    }
}
