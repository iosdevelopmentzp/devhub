import DevHubDomain
import Foundation

package final class SpyClipboardHistoryRepository: ClipboardHistoryRepository, @unchecked Sendable {
    package enum Call: Hashable {
        case load(ClipboardStorage)
        case record(ignoring: Set<String>)
        case setStorage(ClipboardStorage)
        case moveToTop(String)
        case pin(String, name: String)
        case unpin(String)
        case delete(String)
        case clear
        case thumbnail(String)
        case imageFile(String)
        case flush
        case close
    }

    private let lock = NSLock()
    private var _calls: [Call] = []
    private var _loadOutcome = ClipboardLoadOutcome.loaded
    private var _thumbnails: [String: Data] = [:]
    private var _imageFiles: [String: URL] = [:]
    private var _recording = 0
    private var continuations: [AsyncStream<ClipboardHistory>.Continuation] = []

    package init() {}

    package var calls: [Call] {
        lock.withLock { _calls }
    }

    package var recording: Int {
        lock.withLock { _recording }
    }

    package var loadOutcome: ClipboardLoadOutcome {
        get { lock.withLock { _loadOutcome } }
        set { lock.withLock { _loadOutcome = newValue } }
    }

    package var thumbnails: [String: Data] {
        get { lock.withLock { _thumbnails } }
        set { lock.withLock { _thumbnails = newValue } }
    }

    package var imageFiles: [String: URL] {
        get { lock.withLock { _imageFiles } }
        set { lock.withLock { _imageFiles = newValue } }
    }

    package func changes() -> AsyncStream<ClipboardHistory> {
        let (stream, continuation) = AsyncStream<ClipboardHistory>.makeStream()
        lock.withLock { continuations.append(continuation) }
        return stream
    }

    package func emit(_ history: ClipboardHistory) {
        lock.withLock { continuations }.forEach { $0.yield(history) }
    }

    package func load(storage: ClipboardStorage) async -> ClipboardLoadOutcome {
        lock.withLock {
            _calls.append(.load(storage))
            return _loadOutcome
        }
    }

    package func record(_ captures: AsyncStream<ClipboardCapture>, ignoring appIDs: Set<String>) async {
        lock.withLock {
            _calls.append(.record(ignoring: appIDs))
            _recording += 1
        }
        for await _ in captures {}
        lock.withLock { _recording -= 1 }
    }

    package func setStorage(_ storage: ClipboardStorage) async {
        append(.setStorage(storage))
    }

    package func moveToTop(_ id: ClipboardItem.ID) async {
        append(.moveToTop(id))
    }

    package func pin(_ id: ClipboardItem.ID, name: String) async {
        append(.pin(id, name: name))
    }

    package func unpin(_ id: ClipboardItem.ID) async {
        append(.unpin(id))
    }

    package func delete(_ id: ClipboardItem.ID) async {
        append(.delete(id))
    }

    package func clear() async {
        append(.clear)
    }

    package func thumbnail(for id: ClipboardItem.ID) async -> Data? {
        lock.withLock {
            _calls.append(.thumbnail(id))
            return _thumbnails[id]
        }
    }

    package func imageFile(for id: ClipboardItem.ID) async -> URL? {
        lock.withLock {
            _calls.append(.imageFile(id))
            return _imageFiles[id]
        }
    }

    package func flush() async {
        append(.flush)
    }

    package func close() async {
        append(.close)
    }

    private func append(_ call: Call) {
        lock.withLock { _calls.append(call) }
    }
}
