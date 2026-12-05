import AppKit
import DevHubDomain

@MainActor
final class ClipboardThumbnailCache {
    static let limit = 64

    private var images: [ClipboardItem.ID: NSImage] = [:]
    private var order: [ClipboardItem.ID] = []

    var count: Int {
        images.count
    }

    func image(for id: ClipboardItem.ID) -> NSImage? {
        images[id]
    }

    func insert(_ image: NSImage, for id: ClipboardItem.ID) {
        if images[id] == nil {
            order.append(id)
        }
        images[id] = image
        while order.count > Self.limit {
            images[order.removeFirst()] = nil
        }
    }

    func keep(_ ids: Set<ClipboardItem.ID>) {
        order.removeAll { ids.contains($0) == false }
        images = images.filter { ids.contains($0.key) }
    }
}
