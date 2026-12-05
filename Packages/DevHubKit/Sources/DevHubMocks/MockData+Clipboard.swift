import Foundation
import DevHubDomain

extension MockData {
    package static let clipboardItems: [ClipboardItem] = [
        ClipboardItem(
            id: "clip-pinned-curl",
            content: .text("curl -s https://api.example.com/v1/status | jq ."),
            contentHash: "pinned-curl",
            byteCount: 50,
            sourceApp: ClipboardSourceApp(bundleID: "com.apple.Terminal", name: "Terminal"),
            copiedAt: ago(minutes: 60 * 26),
            pinName: "Status check"
        ),
        ClipboardItem(
            id: "clip-branch",
            content: .text("feature/ABC-123-short-title"),
            contentHash: "branch",
            byteCount: 27,
            sourceApp: ClipboardSourceApp(bundleID: "com.apple.dt.Xcode", name: "Xcode"),
            copiedAt: ago(minutes: 2),
            pinName: nil
        ),
        ClipboardItem(
            id: "clip-screenshot",
            content: .image(ClipboardImageInfo(width: 1280, height: 720)),
            contentHash: "screenshot",
            byteCount: 348_160,
            sourceApp: ClipboardSourceApp(bundleID: "com.apple.Preview", name: "Preview"),
            copiedAt: ago(minutes: 14),
            pinName: nil
        ),
        ClipboardItem(
            id: "clip-swift",
            content: .text("let store = ClipboardStore(clipboard: clipboard, history: history)\nstore.turnOn()"),
            contentHash: "swift",
            byteCount: 86,
            sourceApp: ClipboardSourceApp(bundleID: "com.apple.dt.Xcode", name: "Xcode"),
            copiedAt: ago(minutes: 60 * 25),
            pinName: nil
        ),
    ]
}
