import AppKit
import DevHubDomain
import Foundation

enum ClipboardSample {
    static let start = Date(timeIntervalSince1970: 1_800_000_000)
    static let xcode = ClipboardSourceApp(bundleID: "com.apple.dt.Xcode", name: "Xcode")
    static let preview = ClipboardSourceApp(bundleID: "com.apple.Preview", name: "Preview")

    static let branch = ClipboardItem(id: "branch", content: .text("feature/ABC-123-short-title"), contentHash: "h1", byteCount: 27, sourceApp: xcode, copiedAt: start, pinName: nil)
    static let screenshot = ClipboardItem(id: "shot", content: .image(ClipboardImageInfo(width: 1280, height: 720)), contentHash: "h2", byteCount: 348_160, sourceApp: preview, copiedAt: start.addingTimeInterval(-60), pinName: nil)
    static let snippet = ClipboardItem(id: "snippet", content: .text("curl -s https://api.example.com/v1/status"), contentHash: "h3", byteCount: 41, sourceApp: nil, copiedAt: start.addingTimeInterval(-90_000), pinName: "Status check")
    static let yesterday = ClipboardItem(id: "old", content: .text("git rebase origin/main"), contentHash: "h4", byteCount: 22, sourceApp: xcode, copiedAt: start.addingTimeInterval(-86_400), pinName: nil)

    static var pngData: Data {
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 4, pixelsHigh: 4, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)
        return bitmap?.representation(using: .png, properties: [:]) ?? Data()
    }

    static var turnedOn: ClipboardSettings {
        var settings = ClipboardSettings.initial
        settings.wasTurnedOn = true
        settings.isRecording = true
        return settings
    }
}
