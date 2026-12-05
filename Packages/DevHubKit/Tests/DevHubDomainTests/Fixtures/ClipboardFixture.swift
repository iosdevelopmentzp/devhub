import Foundation
@testable import DevHubDomain

enum ClipboardFixture {
    static let start = Date(timeIntervalSince1970: 1_800_000_000)
    static let xcode = ClipboardSourceApp(bundleID: "com.apple.dt.Xcode", name: "Xcode")
    static let passwords = ClipboardSourceApp(bundleID: "com.apple.Passwords", name: "Passwords")

    static func at(_ seconds: TimeInterval) -> Date {
        start.addingTimeInterval(seconds)
    }

    static func daysAgo(_ days: Double) -> Date {
        start.addingTimeInterval(-days * 86_400)
    }

    static func capture(_ payload: ClipboardPayload, types: [String] = ["public.utf8-plain-text"], app: ClipboardSourceApp? = xcode, looksSecret: Bool = false) -> ClipboardCapture {
        ClipboardCapture(types: types, sourceApp: app, payload: payload, looksSecret: looksSecret, capturedAt: start)
    }

    static func text(_ id: String, at date: Date = start, bytes: Int = 10, pin: String? = nil) -> ClipboardItem {
        ClipboardItem(id: id, content: .text(id), contentHash: "hash-\(id)", byteCount: bytes, sourceApp: xcode, copiedAt: date, pinName: pin)
    }

    static func image(_ id: String, at date: Date = start, bytes: Int = 1_000, pin: String? = nil) -> ClipboardItem {
        ClipboardItem(id: id, content: .image(ClipboardImageInfo(width: 10, height: 10)), contentHash: "hash-\(id)", byteCount: bytes, sourceApp: xcode, copiedAt: date, pinName: pin)
    }
}
