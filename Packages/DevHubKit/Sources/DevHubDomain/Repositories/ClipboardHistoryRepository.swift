import Foundation

package protocol ClipboardHistoryRepository: Sendable {
    func changes() -> AsyncStream<ClipboardHistory>
    func load(storage: ClipboardStorage) async -> ClipboardLoadOutcome
    func record(_ captures: AsyncStream<ClipboardCapture>, ignoring appIDs: Set<String>) async
    func setStorage(_ storage: ClipboardStorage) async
    func moveToTop(_ id: ClipboardItem.ID) async
    func pin(_ id: ClipboardItem.ID, name: String) async
    func unpin(_ id: ClipboardItem.ID) async
    func delete(_ id: ClipboardItem.ID) async
    func clear() async
    func thumbnail(for id: ClipboardItem.ID) async -> Data?
    func imageFile(for id: ClipboardItem.ID) async -> URL?
    func flush() async
    func close() async
}
