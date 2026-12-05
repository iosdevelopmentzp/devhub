import AppKit
import Testing
@testable import DevHubPresentation

@MainActor
@Suite struct ClipboardThumbnailCacheTests {
    @Test func theOldestImageGoesOverTheLimit() {
        let cache = ClipboardThumbnailCache()

        for index in 0...ClipboardThumbnailCache.limit {
            cache.insert(NSImage(), for: "item-\(index)")
        }

        #expect(cache.count == ClipboardThumbnailCache.limit)
        #expect(cache.image(for: "item-0") == nil)
        #expect(cache.image(for: "item-1") != nil)
    }

    @Test func keepDropsTheImagesOfRemovedItems() {
        let cache = ClipboardThumbnailCache()
        cache.insert(NSImage(), for: "a")
        cache.insert(NSImage(), for: "b")

        cache.keep(["b"])

        #expect(cache.image(for: "a") == nil)
        #expect(cache.image(for: "b") != nil)
    }
}
