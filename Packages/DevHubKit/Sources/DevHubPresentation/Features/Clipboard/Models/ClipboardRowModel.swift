import Foundation
import DevHubDomain

struct ClipboardRowModel: Identifiable, Equatable {
    let id: ClipboardItem.ID
    var kind: ClipboardKind
    var name: String?
    var preview: String
    var imageText: String?
    var sizeText: String
    var source: String?
    var copiedAt: Date
    var isPinned: Bool
    var pinTitle: String
    var pinIcon: String
    var confirmsDelete: Bool

    static let preview = ClipboardRowModel(
        id: "clip-branch",
        kind: .text,
        name: nil,
        preview: "feature/ABC-123-short-title",
        imageText: nil,
        sizeText: "27 bytes",
        source: "Xcode",
        copiedAt: Date(timeIntervalSince1970: 1_800_000_000),
        isPinned: false,
        pinTitle: "Pin…",
        pinIcon: "pin",
        confirmsDelete: false
    )

    static let imagePreview = ClipboardRowModel(
        id: "clip-screenshot",
        kind: .image,
        name: "Login screen",
        preview: "",
        imageText: "1280 × 720 · 340 KB",
        sizeText: "340 KB",
        source: "Preview",
        copiedAt: Date(timeIntervalSince1970: 1_800_000_000),
        isPinned: true,
        pinTitle: "Unpin",
        pinIcon: "pin.slash",
        confirmsDelete: true
    )
}
