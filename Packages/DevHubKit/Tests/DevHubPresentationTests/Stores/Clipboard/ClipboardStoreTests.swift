import DevHubDomain
import DevHubMocks
import DevHubTestSupport
import Foundation
import Testing
@testable import DevHubPresentation

@MainActor
@Suite struct ClipboardStoreTests {
    private let harness = StoreHarness()

    private var clipboard: SpyClipboardRepository { harness.spies.clipboard }
    private var history: SpyClipboardHistoryRepository { harness.spies.clipboardHistory }
    private var defaults: InMemoryKeyValueStore { harness.store }
    private var activity: ActivityLog { harness.activity }

    private func makeStore(settings: ClipboardSettings? = nil) -> ClipboardStore {
        if let settings {
            defaults.encode(settings, forKey: ClipboardStore.settingsKey)
        }
        return harness.clipboard
    }

    private var savedSettings: ClipboardSettings? {
        defaults.decode(ClipboardSettings.self, forKey: ClipboardStore.settingsKey)
    }

    // MARK: - On and off

    @Test func theHistoryIsOffAtFirstAndReadsNothing() async throws {
        let store = makeStore()

        await store.start()

        #expect(store.settings.wasTurnedOn == false)
        #expect(store.isRecording == false)
        #expect(history.calls.isEmpty)
        #expect(clipboard.calls.isEmpty)
    }

    @Test func turnOnLoadsAndStartsTheRecording() async throws {
        let store = makeStore()
        await store.start()

        await store.turnOn()

        #expect(store.isRecording)
        #expect(savedSettings?.recordsNow == true)
        #expect(clipboard.calls == [.captures(ignoring: ClipboardSettings.initial.ignoredAppIDs)])
        try await waitUntil { history.recording == 1 }
        #expect(history.calls == [.load(.standard), .record(ignoring: ClipboardSettings.initial.ignoredAppIDs)])
    }

    @Test func aTurnedOnHistoryRecordsFromTheStart() async throws {
        let store = makeStore(settings: ClipboardSample.turnedOn)

        await store.start()
        await store.start()

        #expect(store.isRecording)
        #expect(clipboard.calls.count == 1)
        #expect(store.isLoaded)
    }

    @Test func pauseStopsTheStreamAndKeepsTheHistory() async throws {
        let store = makeStore(settings: ClipboardSample.turnedOn)
        await store.start()
        history.emit(ClipboardHistory(items: [ClipboardSample.branch], skipped: [:], failure: nil))
        try await waitUntil { store.items.count == 1 }
        try await waitUntil { clipboard.openStreams == 1 }

        store.setRecording(false)

        #expect(store.isRecording == false)
        #expect(savedSettings?.isRecording == false)
        try await waitUntil { clipboard.openStreams == 0 }
        #expect(store.items.count == 1)

        store.setRecording(true)

        #expect(store.isRecording)
        try await waitUntil { clipboard.openStreams == 1 }
    }

    @Test func aPausedHistoryStaysPausedAfterARestart() async throws {
        var settings = ClipboardSample.turnedOn
        settings.isRecording = false
        let store = makeStore(settings: settings)

        await store.start()

        #expect(store.isRecording == false)
        #expect(clipboard.calls.isEmpty)
        #expect(history.calls == [.load(.standard)])
    }

    // MARK: - Items

    @Test func aCopyOfATextWritesItAndMovesTheItemWithoutASecondItem() async throws {
        let store = makeStore(settings: ClipboardSample.turnedOn)
        await store.start()
        history.emit(ClipboardHistory(items: [ClipboardSample.branch], skipped: [:], failure: nil))
        try await waitUntil { store.items.count == 1 }

        let copied = await store.copy("branch")

        #expect(copied)
        #expect(clipboard.calls.contains(.writeText("feature/ABC-123-short-title")))
        #expect(history.calls.last == .moveToTop("branch"))
        #expect(store.items.count == 1)
    }

    @Test func aCopyOfAnImageWritesItsFile() async throws {
        let file = URL(fileURLWithPath: "/tmp/shot.png")
        history.imageFiles = ["shot": file]
        let store = makeStore(settings: ClipboardSample.turnedOn)
        await store.start()
        history.emit(ClipboardHistory(items: [ClipboardSample.screenshot], skipped: [:], failure: nil))
        try await waitUntil { store.items.count == 1 }

        #expect(await store.copy("shot"))
        #expect(clipboard.calls.contains(.writeImage(file)))
    }

    @Test func aFailedCopyIsLoggedWithoutTheContent() async throws {
        clipboard.error = ClipboardError.writeRefused
        let store = makeStore(settings: ClipboardSample.turnedOn)
        await store.start()
        history.emit(ClipboardHistory(items: [ClipboardSample.branch], skipped: [:], failure: nil))
        try await waitUntil { store.items.count == 1 }

        #expect(await store.copy("branch") == false)
        #expect(history.calls.contains(.moveToTop("branch")) == false)
        let event = try #require(activity.events.first)
        #expect(event.outcome == .failure)
        #expect(event.title.contains("feature") == false)
        #expect(event.detail.contains("feature") == false)
    }

    @Test func aMissingImageFileFailsTheCopy() async throws {
        let store = makeStore(settings: ClipboardSample.turnedOn)
        await store.start()
        history.emit(ClipboardHistory(items: [ClipboardSample.screenshot], skipped: [:], failure: nil))
        try await waitUntil { store.items.count == 1 }

        #expect(await store.copy("shot") == false)
        #expect(activity.events.first?.detail == ClipboardError.imageMissing.localizedDescription)
    }

    @Test func pinUnpinDeleteAndClearGoToTheHistory() async throws {
        let store = makeStore(settings: ClipboardSample.turnedOn)

        await store.pin("branch", name: "Branch")
        await store.unpin("branch")
        await store.delete("shot")
        await store.clear()

        #expect(history.calls == [.pin("branch", name: "Branch"), .unpin("branch"), .delete("shot"), .clear])
    }

    // MARK: - Snapshots

    @Test func skippedCopiesShowUntilDismissed() async throws {
        let store = makeStore(settings: ClipboardSample.turnedOn)
        await store.start()

        history.emit(ClipboardHistory(items: [], skipped: [.secret: 3, .marked: 1], failure: nil))
        try await waitUntil { store.skipped[.secret] == 3 }
        #expect(store.skippedNotice == "3 copies were skipped because they looked like secrets.")

        store.dismissSkipped()
        #expect(store.skippedNotice == nil)

        history.emit(ClipboardHistory(items: [], skipped: [.secret: 4, .marked: 1], failure: nil))
        try await waitUntil { store.skipped[.secret] == 1 }
        #expect(store.skipped[.marked] == nil)
    }

    @Test func aSaveFailureIsLoggedOnce() async throws {
        let store = makeStore(settings: ClipboardSample.turnedOn)
        await store.start()

        history.emit(ClipboardHistory(items: [], skipped: [:], failure: "Could not write history.json of the clipboard history."))
        history.emit(ClipboardHistory(items: [ClipboardSample.branch], skipped: [:], failure: "Could not write history.json of the clipboard history."))
        try await waitUntil { store.items.count == 1 }

        #expect(activity.events.count == 1)
        #expect(activity.events.first?.title == ClipboardText.saveFailed)
    }

    @Test func anUnreadableHistoryIsLogged() async throws {
        history.loadOutcome = .unreadable("The data is not valid JSON.")
        let store = makeStore(settings: ClipboardSample.turnedOn)

        await store.start()

        #expect(activity.events.first?.title == ClipboardText.readFailed)
        #expect(activity.events.first?.outcome == .failure)
    }

    @Test func sectionsAreBuiltAgainOnlyWhenTheInputChanges() async throws {
        let store = makeStore(settings: ClipboardSample.turnedOn)
        await store.start()
        history.emit(ClipboardHistory(items: [ClipboardSample.branch, ClipboardSample.snippet], skipped: [:], failure: nil))
        try await waitUntil { store.items.count == 2 }

        let first = store.sections(query: "", now: ClipboardSample.start)
        #expect(first.map(\.id).first == ClipboardSectionMapper.pinnedID)
        #expect(store.sections(query: "", now: ClipboardSample.start) == first)

        store.kind = .images
        #expect(store.sections(query: "", now: ClipboardSample.start).isEmpty)
        store.kind = .all
        #expect(store.sections(query: "status", now: ClipboardSample.start).flatMap(\.rows).map(\.id) == ["snippet"])
    }

    // MARK: - Settings

    @Test func theKeepTimeAndTheMemorySwitchAreSavedAndSent() async throws {
        let store = makeStore(settings: ClipboardSample.turnedOn)

        await store.setKeepDays(30)
        await store.setKeepDays(5)
        await store.setMemoryOnly(true)

        let expected = ClipboardStorage(keepDays: 30, isMemoryOnly: true)
        #expect(savedSettings?.storage == expected)
        #expect(history.calls == [.setStorage(ClipboardStorage(keepDays: 30, isMemoryOnly: false)), .setStorage(expected)])
    }

    @Test func anIgnoredAppRestartsTheRecordingWithTheNewList() async throws {
        let store = makeStore(settings: ClipboardSample.turnedOn)
        await store.start()
        try await waitUntil { clipboard.openStreams == 1 }

        store.ignore(ClipboardSample.xcode)

        let ids = ClipboardSettings.initial.ignoredAppIDs.union([ClipboardSample.xcode.bundleID])
        #expect(clipboard.calls.last == .captures(ignoring: ids))
        #expect(savedSettings?.ignoredAppIDs == ids)
        try await waitUntil { clipboard.openStreams == 1 }

        store.stopIgnoring(ClipboardSample.xcode.bundleID)

        #expect(clipboard.calls.last == .captures(ignoring: ClipboardSettings.initial.ignoredAppIDs))
    }

    @Test func theRunningAppsAreRead() async throws {
        clipboard.apps = [ClipboardSample.xcode]
        let store = makeStore()

        await store.refreshRunningApps()

        #expect(store.runningApps == [ClipboardSample.xcode])
    }

    @Test func aThumbnailIsReadOnceAndKeptInTheCache() async throws {
        history.thumbnails = ["shot": ClipboardSample.pngData]
        let store = makeStore()

        let first = await store.thumbnail(for: "shot")
        let second = await store.thumbnail(for: "shot")

        #expect(first != nil)
        #expect(second === first)
        #expect(store.cachedThumbnail(for: "shot") === first)
        #expect(store.cachedThumbnail(for: "other") == nil)
        #expect(history.calls.filter { $0 == .thumbnail("shot") }.count == 1)
    }

    @Test func shutdownStopsTheRecordingAndSaves() async throws {
        let store = makeStore(settings: ClipboardSample.turnedOn)
        await store.start()

        await store.shutdown()

        #expect(store.isRecording == false)
        #expect(history.calls.last == .close)
        try await waitUntil { clipboard.openStreams == 0 }
    }
}
