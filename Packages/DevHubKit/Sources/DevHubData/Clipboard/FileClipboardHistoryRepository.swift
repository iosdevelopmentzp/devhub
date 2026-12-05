import Foundation
import DevHubDomain

actor FileClipboardHistoryRepository: ClipboardHistoryRepository {
    typealias Pause = @Sendable (_ seconds: TimeInterval) async throws -> Void

    static let saveDelay: TimeInterval = 2

    private let files: ClipboardFileStore
    private let limits: ClipboardLimits
    private let pause: Pause
    private let now: @Sendable () -> Date
    private let makeID: @Sendable () -> String

    private var items: [ClipboardItem] = []
    private var skipped: [ClipboardSkipReason: Int] = [:]
    private var failure: String?
    private var storage = ClipboardStorage.standard
    private var observers: [UUID: AsyncStream<ClipboardHistory>.Continuation] = [:]
    private var saveTask: Task<Void, Never>?

    init(
        permanentRoot: URL,
        temporaryRoot: URL,
        limits: ClipboardLimits,
        pause: @escaping Pause,
        now: @escaping @Sendable () -> Date,
        makeID: @escaping @Sendable () -> String
    ) {
        self.files = ClipboardFileStore(permanentRoot: permanentRoot, temporaryRoot: temporaryRoot)
        self.limits = limits
        self.pause = pause
        self.now = now
        self.makeID = makeID
    }

    static func sleep(_ seconds: TimeInterval) async throws {
        try await Task.sleep(for: .seconds(seconds), tolerance: .seconds(seconds / 5))
    }

    nonisolated func changes() -> AsyncStream<ClipboardHistory> {
        AsyncStream(bufferingPolicy: .bufferingNewest(1)) { continuation in
            let id = UUID()
            Task { await self.addObserver(continuation, id: id) }
            continuation.onTermination = { _ in
                Task { await self.removeObserver(id) }
            }
        }
    }

    func load(storage: ClipboardStorage) async -> ClipboardLoadOutcome {
        self.storage = storage
        files.emptyTemporary()
        let outcome: ClipboardLoadOutcome
        do {
            items = try files.readHistory()
            outcome = .loaded
            applyRetention()
            files.removeOrphans(keeping: Set(items.map(\.id)))
        } catch {
            items = []
            outcome = .unreadable(error.localizedDescription)
        }
        publish()
        return outcome
    }

    func record(_ captures: AsyncStream<ClipboardCapture>, ignoring appIDs: Set<String>) async {
        for await capture in captures {
            receive(capture, ignoring: appIDs)
        }
    }

    func setStorage(_ storage: ClipboardStorage) async {
        let movesFiles = storage.isMemoryOnly != self.storage.isMemoryOnly
        self.storage = storage
        if movesFiles {
            for item in items where item.kind == .image && item.isPinned == false {
                moveFiles(of: item.id, toTemporary: storage.isMemoryOnly)
            }
        }
        applyRetention()
        publish()
        saveNow()
    }

    func moveToTop(_ id: ClipboardItem.ID) async {
        update(id) { $0.copiedAt = now() }
    }

    func pin(_ id: ClipboardItem.ID, name: String) async {
        update(id) { $0.pinName = name.trimmingCharacters(in: .whitespacesAndNewlines) }
        guard storage.isMemoryOnly, item(id)?.kind == .image else { return }
        moveFiles(of: id, toTemporary: false)
    }

    func unpin(_ id: ClipboardItem.ID) async {
        guard let item = item(id), item.isPinned else { return }
        if storage.isMemoryOnly, item.kind == .image {
            moveFiles(of: id, toTemporary: true)
        }
        update(id) { $0.pinName = nil }
    }

    func delete(_ id: ClipboardItem.ID) async {
        guard items.contains(where: { $0.id == id }) else { return }
        items.removeAll { $0.id == id }
        files.removeImage(id: id)
        changed()
    }

    func clear() async {
        let removed = items.filter { $0.isPinned == false }
        guard removed.isEmpty == false else { return }
        items.removeAll { $0.isPinned == false }
        removed.filter { $0.kind == .image }.forEach { files.removeImage(id: $0.id) }
        changed()
    }

    func thumbnail(for id: ClipboardItem.ID) async -> Data? {
        guard let item = item(id), item.kind == .image else { return nil }
        return files.thumbnail(id: id, temporary: isTemporary(item))
    }

    func imageFile(for id: ClipboardItem.ID) async -> URL? {
        guard let item = item(id), item.kind == .image else { return nil }
        return files.image(id: id, temporary: isTemporary(item))
    }

    func flush() async {
        guard saveTask != nil else { return }
        saveNow()
    }

    func close() async {
        await flush()
        files.emptyTemporary()
    }

    // MARK: - Capture

    private func receive(_ capture: ClipboardCapture, ignoring appIDs: Set<String>) {
        let hash = ClipboardContentHasher.hash(of: capture.payload)
        switch ClipboardCapturePolicy.decision(for: capture, contentHash: hash, history: items, ignoring: appIDs, limits: limits) {
        case .skip(let reason):
            count(reason)
        case .moveToTop(let id):
            update(id) {
                $0.copiedAt = capture.capturedAt
                $0.sourceApp = capture.sourceApp ?? $0.sourceApp
            }
        case .keep:
            guard let hash, let item = makeItem(from: capture, hash: hash) else { return }
            items.insert(item, at: 0)
            changed()
        }
    }

    private func makeItem(from capture: ClipboardCapture, hash: String) -> ClipboardItem? {
        let id = makeID()
        switch capture.payload {
        case .text(let text):
            return ClipboardItem(id: id, content: .text(text), contentHash: hash, byteCount: text.utf8.count, sourceApp: capture.sourceApp, copiedAt: capture.capturedAt, pinName: nil)
        case .image(let data):
            guard let image = ClipboardThumbnailer.prepare(data) else {
                count(.unreadable)
                return nil
            }
            do {
                try files.writeImage(image, id: id, temporary: storage.isMemoryOnly)
            } catch {
                files.removeImage(id: id)
                fail(error)
                return nil
            }
            let info = ClipboardImageInfo(width: image.width, height: image.height)
            return ClipboardItem(id: id, content: .image(info), contentHash: hash, byteCount: image.png.count, sourceApp: capture.sourceApp, copiedAt: capture.capturedAt, pinName: nil)
        case .notRead, .empty:
            return nil
        }
    }

    private func count(_ reason: ClipboardSkipReason) {
        skipped[reason, default: 0] += 1
        publish()
    }

    // MARK: - State

    private func item(_ id: ClipboardItem.ID) -> ClipboardItem? {
        items.first { $0.id == id }
    }

    private func isTemporary(_ item: ClipboardItem) -> Bool {
        storage.isMemoryOnly && item.isPinned == false
    }

    private func update(_ id: ClipboardItem.ID, _ change: (inout ClipboardItem) -> Void) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        change(&items[index])
        changed()
    }

    private func moveFiles(of id: ClipboardItem.ID, toTemporary temporary: Bool) {
        do {
            try files.moveImage(id: id, toTemporary: temporary)
        } catch {
            fail(error)
        }
    }

    private func changed() {
        applyRetention()
        publish()
        scheduleSave()
    }

    private func applyRetention() {
        let kept = ClipboardRetentionPolicy.retained(items, limits: limits, keepDays: storage.keepDays, now: now())
        let keptIDs = Set(kept.map(\.id))
        items.filter { keptIDs.contains($0.id) == false && $0.kind == .image }.forEach { files.removeImage(id: $0.id) }
        items = kept
    }

    private func fail(_ error: any Error) {
        failure = error.localizedDescription
        publish()
    }

    // MARK: - Save

    private func scheduleSave() {
        guard saveTask == nil else { return }
        saveTask = Task { [pause] in
            try? await pause(Self.saveDelay)
            guard Task.isCancelled == false else { return }
            saveNow()
        }
    }

    private func saveNow() {
        saveTask?.cancel()
        saveTask = nil
        let saved = storage.isMemoryOnly ? items.filter(\.isPinned) : items
        do {
            try files.writeHistory(saved)
        } catch {
            fail(error)
        }
    }

    // MARK: - Observers

    private func addObserver(_ continuation: AsyncStream<ClipboardHistory>.Continuation, id: UUID) {
        observers[id] = continuation
        continuation.yield(snapshot)
    }

    private func removeObserver(_ id: UUID) {
        observers[id] = nil
    }

    private var snapshot: ClipboardHistory {
        ClipboardHistory(items: items, skipped: skipped, failure: failure)
    }

    private func publish() {
        let snapshot = snapshot
        observers.values.forEach { $0.yield(snapshot) }
    }
}
