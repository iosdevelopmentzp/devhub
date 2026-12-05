import AppKit
import DevHubDomain
import DevHubTestSupport
import Foundation
import Testing
@testable import DevHubData

@Suite(.tags(.integration), .timeLimit(.minutes(1))) struct SystemClipboardRepositoryIntegrationTests {
    private typealias Images = ClipboardImageFixture

    private static let xcode = ClipboardSourceApp(bundleID: "com.apple.dt.Xcode", name: "Xcode")

    private let name = NSPasteboard.Name("devhub.tests.clipboard.\(UUID().uuidString)")
    private let screen = SpyScreenStateRepository()

    private var pasteboard: NSPasteboard {
        NSPasteboard(name: name)
    }

    @Test func aCopiedTextArrivesWithItsAppAndTheSecretFlag() async throws {
        let repository = makeRepository()
        var captures = repository.captures(ignoring: []).makeAsyncIterator()

        write("feature/ABC-123-short-title")
        let plain = try #require(await captures.next())
        write("Authorization: Bearer abc.def")
        let secret = try #require(await captures.next())

        #expect(plain.payload == .text("feature/ABC-123-short-title"))
        #expect(plain.sourceApp == Self.xcode)
        #expect(plain.looksSecret == false)
        #expect(secret.looksSecret)
    }

    @Test func aMarkedCopyIsNotRead() async throws {
        let repository = makeRepository()
        var captures = repository.captures(ignoring: []).makeAsyncIterator()

        pasteboard.clearContents()
        pasteboard.setString("hunter2", forType: .string)
        pasteboard.setData(Data(), forType: NSPasteboard.PasteboardType("org.nspasteboard.ConcealedType"))
        let capture = try #require(await captures.next())

        #expect(capture.payload == .notRead)
        #expect(capture.types.contains("org.nspasteboard.ConcealedType"))
    }

    @Test func aCopyOfAnIgnoredAppIsNotRead() async throws {
        let repository = makeRepository()
        var captures = repository.captures(ignoring: [Self.xcode.bundleID]).makeAsyncIterator()

        write("main")
        let capture = try #require(await captures.next())

        #expect(capture.payload == .notRead)
    }

    @Test func anImageAndFilesAreRead() async throws {
        let repository = makeRepository()
        var captures = repository.captures(ignoring: []).makeAsyncIterator()
        let png = Images.png(width: 20, height: 10)

        pasteboard.clearContents()
        pasteboard.setData(png, forType: .png)
        let image = try #require(await captures.next())
        pasteboard.clearContents()
        pasteboard.writeObjects([URL(fileURLWithPath: "/tmp/a.txt") as NSURL, URL(fileURLWithPath: "/tmp/b.txt") as NSURL])
        let files = try #require(await captures.next())

        #expect(image.payload == .image(png))
        #expect(files.payload == .text("/tmp/a.txt\n/tmp/b.txt"))
    }

    @Test func theOwnWriteIsNotCapturedAgain() async throws {
        let repository = makeRepository()
        var captures = repository.captures(ignoring: []).makeAsyncIterator()

        try await repository.writeText("from the history")
        write("next")
        let capture = try #require(await captures.next())

        #expect(pasteboard.string(forType: .string) == "next")
        #expect(capture.payload == .text("next"))
    }

    @Test func anImageFileIsWrittenAsPNG() async throws {
        let directory = try TemporaryDirectory()
        let file = directory.url.appendingPathComponent("item.png")
        let png = Images.png(width: 8, height: 8)
        try png.write(to: file)

        try await makeRepository().writeImage(at: file)

        #expect(pasteboard.data(forType: .png) == png)
        await #expect(throws: ClipboardError.imageMissing) {
            try await makeRepository().writeImage(at: directory.url.appendingPathComponent("gone.png"))
        }
    }

    @Test func aCopyWhileTheScreenIsLockedArrivesWhenItIsBack() async throws {
        let repository = makeRepository()
        var captures = repository.captures(ignoring: []).makeAsyncIterator()
        try await waitUntil { screen.statesCallCount == 1 }

        screen.emit(.locked)
        write("while locked")
        screen.emit(.active)
        let capture = try #require(await captures.next())

        #expect(capture.payload == .text("while locked"))
    }

    @Test func aClearedPasteboardIsReadAgainUntilItHasContent() async throws {
        let repository = makeRepository()
        var captures = repository.captures(ignoring: []).makeAsyncIterator()

        pasteboard.clearContents()
        try await waitUntil { pasteboard.types?.isEmpty == true }
        write("after the clear")
        let capture = try #require(await captures.next())

        #expect(capture.payload == .text("after the clear"))
    }

    private func makeRepository() -> SystemClipboardRepository {
        SystemClipboardRepository(pasteboardName: name, screen: screen, interval: 0.02, limits: .standard, frontApp: { Self.xcode })
    }

    private func write(_ text: String) {
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
    }
}
