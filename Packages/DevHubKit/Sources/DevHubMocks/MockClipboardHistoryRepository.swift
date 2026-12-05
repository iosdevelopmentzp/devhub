import Foundation
import DevHubDomain

struct MockClipboardHistoryRepository: ClipboardHistoryRepository {
    func changes() -> AsyncStream<ClipboardHistory> {
        AsyncStream { continuation in
            continuation.yield(ClipboardHistory(items: MockData.clipboardItems, skipped: [.secret: 2], failure: nil))
            continuation.finish()
        }
    }

    func load(storage: ClipboardStorage) async -> ClipboardLoadOutcome {
        .loaded
    }

    func record(_ captures: AsyncStream<ClipboardCapture>, ignoring appIDs: Set<String>) async {}

    func setStorage(_ storage: ClipboardStorage) async {}

    func moveToTop(_ id: ClipboardItem.ID) async {}

    func pin(_ id: ClipboardItem.ID, name: String) async {}

    func unpin(_ id: ClipboardItem.ID) async {}

    func delete(_ id: ClipboardItem.ID) async {}

    func clear() async {}

    func thumbnail(for id: ClipboardItem.ID) async -> Data? {
        nil
    }

    func imageFile(for id: ClipboardItem.ID) async -> URL? {
        nil
    }

    func flush() async {}

    func close() async {}
}
