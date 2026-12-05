import DevHubDomain
import DevHubTestSupport
import Foundation
import Testing
@testable import DevHubData

@Suite struct FileClipboardHistoryRepositoryTests {
    private typealias Images = ClipboardImageFixture

    private let directory: TemporaryDirectory
    private let start = Date(timeIntervalSince1970: 1_800_000_000)

    init() throws {
        directory = try TemporaryDirectory()
    }

    private var permanent: URL {
        directory.url.appendingPathComponent("Clipboard", isDirectory: true)
    }

    private var temporary: URL {
        directory.url.appendingPathComponent("Temporary", isDirectory: true)
    }

    // MARK: - Record

    @Test func aTextIsKeptAndSavedWithPrivateModes() async throws {
        let repository = makeRepository()
        _ = await repository.load(storage: .standard)

        await record(repository, [text("feature/ABC-123-short-title", at: 0)])
        await repository.flush()

        let history = try await current(repository)
        #expect(history.items.map(\.text) == ["feature/ABC-123-short-title"])
        #expect(history.items.first?.byteCount == 27)
        #expect(history.items.first?.sourceApp?.name == "Xcode")
        #expect(try mode(of: permanent) == 0o700)
        #expect(try mode(of: permanent.appendingPathComponent("history.json")) == 0o600)
        #expect(try permanent.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true)

        let reloaded = makeRepository()
        _ = await reloaded.load(storage: .standard)
        #expect(try await current(reloaded).items == history.items)
    }

    @Test func anImageWritesItsFileAndThumbnail() async throws {
        let repository = makeRepository()
        _ = await repository.load(storage: .standard)

        await record(repository, [image(Images.png(width: 1_280, height: 720), at: 0)])

        let item = try #require(try await current(repository).items.first)
        #expect(item.content == .image(ClipboardImageInfo(width: 1_280, height: 720)))
        let file = try #require(await repository.imageFile(for: item.id))
        #expect(file.path.hasPrefix(permanent.path))
        #expect(try mode(of: file) == 0o600)
        let thumbnail = try #require(await repository.thumbnail(for: item.id))
        #expect(Images.size(of: thumbnail)?.width == 256)
    }

    @Test func theSameContentAgainMovesTheItemToTheTop() async throws {
        let repository = makeRepository()
        _ = await repository.load(storage: .standard)

        await record(repository, [text("a", at: 0), text("b", at: 1), text("a", at: 2)])

        let items = try await current(repository).items
        #expect(items.map(\.text) == ["a", "b"])
        #expect(items.first?.copiedAt == start.addingTimeInterval(2))
    }

    @Test func skippedCopiesAreCountedAndNotKept() async throws {
        let repository = makeRepository()
        _ = await repository.load(storage: .standard)

        await record(repository, [
            capture(.text("token=abc"), at: 0, looksSecret: true),
            capture(.notRead, at: 1, types: ["org.nspasteboard.ConcealedType"]),
            capture(.text(String(repeating: "a", count: 101)), at: 2),
            capture(.image(Data("no image".utf8)), at: 3),
        ])

        let history = try await current(repository)
        #expect(history.items.isEmpty)
        #expect(history.skipped == [.secret: 1, .marked: 1, .tooLarge: 1, .unreadable: 1])
    }

    @Test func anIgnoredAppIsSkipped() async throws {
        let repository = makeRepository()
        _ = await repository.load(storage: .standard)

        await record(repository, [text("main", at: 0)], ignoring: ["com.apple.dt.Xcode"])

        #expect(try await current(repository).skipped == [.ignoredApp: 1])
    }

    // MARK: - Files

    @Test func aBrokenFileGivesAnEmptyHistory() async throws {
        try FileManager.default.createDirectory(at: permanent, withIntermediateDirectories: true)
        try Data("{ broken".utf8).write(to: permanent.appendingPathComponent("history.json"))
        let repository = makeRepository()

        let outcome = await repository.load(storage: .standard)

        guard case .unreadable = outcome else {
            Issue.record("Expected an unreadable history, got \(outcome)")
            return
        }
        #expect(try await current(repository).items.isEmpty)
    }

    @Test func aFileWithoutAnItemIsRemovedAtStart() async throws {
        let images = permanent.appendingPathComponent("images", isDirectory: true)
        try FileManager.default.createDirectory(at: images, withIntermediateDirectories: true)
        try Data([1]).write(to: images.appendingPathComponent("stray.png"))

        _ = await makeRepository().load(storage: .standard)

        #expect(FileManager.default.fileExists(atPath: images.appendingPathComponent("stray.png").path) == false)
    }

    @Test func theStartEmptiesTheTemporaryFolder() async throws {
        try FileManager.default.createDirectory(at: temporary, withIntermediateDirectories: true)
        try Data([1]).write(to: temporary.appendingPathComponent("left.png"))

        _ = await makeRepository().load(storage: .standard)

        #expect(FileManager.default.fileExists(atPath: temporary.path) == false)
    }

    @Test func clearRemovesTheItemsThatAreNotPinnedWithTheirFiles() async throws {
        let repository = makeRepository()
        _ = await repository.load(storage: .standard)
        await record(repository, [image(Images.png(width: 10, height: 10), at: 0), text("keep", at: 1)])
        let items = try await current(repository).items
        let imageID = try #require(items.first { $0.kind == .image }?.id)
        let textID = try #require(items.first { $0.kind == .text }?.id)
        let file = try #require(await repository.imageFile(for: imageID))
        await repository.pin(textID, name: " Snippet ")

        await repository.clear()

        let left = try await current(repository).items
        #expect(left.map(\.id) == [textID])
        #expect(left.first?.pinName == "Snippet")
        #expect(FileManager.default.fileExists(atPath: file.path) == false)
    }

    @Test func deleteRemovesTheFilesOfTheItem() async throws {
        let repository = makeRepository()
        _ = await repository.load(storage: .standard)
        await record(repository, [image(Images.png(width: 10, height: 10), at: 0)])
        let id = try #require(try await current(repository).items.first?.id)
        let file = try #require(await repository.imageFile(for: id))

        await repository.delete(id)

        #expect(try await current(repository).items.isEmpty)
        #expect(FileManager.default.fileExists(atPath: file.path) == false)
        #expect(await repository.thumbnail(for: id) == nil)
    }

    @Test func anImageOverTheCountLimitLosesItsFiles() async throws {
        let repository = makeRepository()
        _ = await repository.load(storage: .standard)
        await record(repository, [image(Images.png(width: 10, height: 10), at: 0)])
        let first = try #require(try await current(repository).items.first?.id)
        let file = try #require(await repository.imageFile(for: first))

        await record(repository, [image(Images.png(width: 20, height: 10), at: 1)])

        let items = try await current(repository).items
        #expect(items.count == 1)
        #expect(items.first?.id != first)
        #expect(FileManager.default.fileExists(atPath: file.path) == false)
    }

    @Test func moveToTopGivesTheItemTheTimeOfNow() async throws {
        let repository = makeRepository()
        _ = await repository.load(storage: .standard)
        await record(repository, [text("a", at: -20), text("b", at: -10)])
        let a = try #require(try await current(repository).items.last?.id)

        await repository.moveToTop(a)

        let items = try await current(repository).items
        #expect(items.first?.id == a)
        #expect(items.first?.copiedAt == start)
    }

    // MARK: - Memory only

    @Test func theMemoryModeWritesNothingIntoThePermanentFolder() async throws {
        let repository = makeRepository()
        _ = await repository.load(storage: ClipboardStorage(keepDays: 7, isMemoryOnly: true))

        await record(repository, [text("secret plan", at: 0), image(Images.png(width: 10, height: 10), at: 1)])
        await repository.flush()

        let items = try await current(repository).items
        #expect(items.count == 2)
        let imageID = try #require(items.first { $0.kind == .image }?.id)
        #expect(await repository.imageFile(for: imageID)?.path.hasPrefix(temporary.path) == true)
        #expect(try savedItems().isEmpty)
        #expect(try FileManager.default.contentsOfDirectory(atPath: permanent.appendingPathComponent("images").path).isEmpty)
    }

    @Test func aPinnedItemIsSavedAlsoInTheMemoryMode() async throws {
        let repository = makeRepository()
        _ = await repository.load(storage: ClipboardStorage(keepDays: 7, isMemoryOnly: true))
        await record(repository, [image(Images.png(width: 10, height: 10), at: 0), text("other", at: 1)])
        let imageID = try #require(try await current(repository).items.first { $0.kind == .image }?.id)

        await repository.pin(imageID, name: "Logo")
        await repository.flush()

        #expect(try savedItems().map(\.id) == [imageID])
        #expect(await repository.imageFile(for: imageID)?.path.hasPrefix(permanent.path) == true)

        await repository.unpin(imageID)
        await repository.flush()

        #expect(try savedItems().isEmpty)
        #expect(await repository.imageFile(for: imageID)?.path.hasPrefix(temporary.path) == true)
    }

    @Test func closeSavesThePinnedItemsAndEmptiesTheTemporaryFolder() async throws {
        let repository = makeRepository()
        _ = await repository.load(storage: ClipboardStorage(keepDays: 7, isMemoryOnly: true))
        await record(repository, [image(Images.png(width: 10, height: 10), at: 0), text("pinned", at: 1)])
        let textID = try #require(try await current(repository).items.first { $0.kind == .text }?.id)
        await repository.pin(textID, name: "Note")

        await repository.close()

        #expect(try savedItems().map(\.id) == [textID])
        #expect(FileManager.default.fileExists(atPath: temporary.path) == false)
    }

    @Test func switchingToTheMemoryModeRewritesTheFileAtOnce() async throws {
        let repository = makeRepository()
        _ = await repository.load(storage: .standard)
        await record(repository, [text("a", at: 0), image(Images.png(width: 10, height: 10), at: 1)])
        await repository.flush()
        #expect(try savedItems().count == 2)
        let imageID = try #require(try await current(repository).items.first { $0.kind == .image }?.id)

        await repository.setStorage(ClipboardStorage(keepDays: 7, isMemoryOnly: true))

        #expect(try savedItems().isEmpty)
        #expect(await repository.imageFile(for: imageID)?.path.hasPrefix(temporary.path) == true)

        await repository.setStorage(.standard)

        #expect(try savedItems().count == 2)
        #expect(await repository.imageFile(for: imageID)?.path.hasPrefix(permanent.path) == true)
    }

    @Test func aShorterKeepTimeRemovesOldItems() async throws {
        let repository = makeRepository()
        _ = await repository.load(storage: ClipboardStorage(keepDays: 30, isMemoryOnly: false))
        await record(repository, [text("old", at: -3 * 86_400), text("new", at: -60)])

        await repository.setStorage(ClipboardStorage(keepDays: 1, isMemoryOnly: false))

        #expect(try await current(repository).items.map(\.text) == ["new"])
    }

    // MARK: - Helpers

    private func makeRepository() -> FileClipboardHistoryRepository {
        let start = start
        let counter = Counter()
        return FileClipboardHistoryRepository(
            permanentRoot: permanent,
            temporaryRoot: temporary,
            limits: ClipboardLimits(textBytes: 100, textCount: 5, imageBytes: 1_000_000, imageCount: 1),
            pause: { _ in try await Task.sleep(for: .seconds(3_600)) },
            now: { start },
            makeID: { counter.next() }
        )
    }

    private func record(_ repository: FileClipboardHistoryRepository, _ captures: [ClipboardCapture], ignoring: Set<String> = []) async {
        let (stream, continuation) = AsyncStream<ClipboardCapture>.makeStream()
        captures.forEach { continuation.yield($0) }
        continuation.finish()
        await repository.record(stream, ignoring: ignoring)
    }

    private func current(_ repository: FileClipboardHistoryRepository) async throws -> ClipboardHistory {
        var iterator = repository.changes().makeAsyncIterator()
        return try #require(await iterator.next())
    }

    private func savedItems() throws -> [ClipboardItem] {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(ClipboardHistoryFile.self, from: Data(contentsOf: permanent.appendingPathComponent("history.json"))).items
    }

    private func mode(of url: URL) throws -> Int {
        try (FileManager.default.attributesOfItem(atPath: url.path)[.posixPermissions] as? Int) ?? -1
    }

    private func text(_ value: String, at offset: TimeInterval) -> ClipboardCapture {
        capture(.text(value), at: offset)
    }

    private func image(_ data: Data, at offset: TimeInterval) -> ClipboardCapture {
        capture(.image(data), at: offset, types: ["public.png"])
    }

    private func capture(_ payload: ClipboardPayload, at offset: TimeInterval, types: [String] = ["public.utf8-plain-text"], looksSecret: Bool = false) -> ClipboardCapture {
        ClipboardCapture(
            types: types,
            sourceApp: ClipboardSourceApp(bundleID: "com.apple.dt.Xcode", name: "Xcode"),
            payload: payload,
            looksSecret: looksSecret,
            capturedAt: start.addingTimeInterval(offset)
        )
    }
}

private final class Counter: @unchecked Sendable {
    private let lock = NSLock()
    private var value = 0

    func next() -> String {
        lock.withLock {
            value += 1
            return "item-\(value)"
        }
    }
}
