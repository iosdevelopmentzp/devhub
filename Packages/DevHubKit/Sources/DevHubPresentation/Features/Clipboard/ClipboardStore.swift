import AppKit
import Foundation
import Observation
import DevHubDomain
import DevHubUI

@MainActor
@Observable
final class ClipboardStore {
    private(set) var items: [ClipboardItem] = []
    private(set) var settings: ClipboardSettings
    private(set) var skipped: [ClipboardSkipReason: Int] = [:]
    private(set) var runningApps: [ClipboardSourceApp] = []
    private(set) var isLoaded = false
    var kind: ClipboardKindFilter = .all

    @ObservationIgnored private let clipboard: any ClipboardRepository
    @ObservationIgnored private let history: any ClipboardHistoryRepository
    @ObservationIgnored private let store: any KeyValueStore
    @ObservationIgnored private let activity: ActivityLog
    @ObservationIgnored private let thumbnails = ClipboardThumbnailCache()
    @ObservationIgnored private var changesTask: Task<Void, Never>?
    @ObservationIgnored private var recordTask: Task<Void, Never>?
    @ObservationIgnored private var totalSkipped: [ClipboardSkipReason: Int] = [:]
    @ObservationIgnored private var dismissedSkipped: [ClipboardSkipReason: Int] = [:]
    @ObservationIgnored private var lastFailure: String?
    @ObservationIgnored private var revision = 0
    @ObservationIgnored private var cachedSections: (key: SectionKey, sections: [ClipboardSectionModel])?

    private struct SectionKey: Equatable {
        let revision: Int
        let kind: ClipboardKindFilter
        let query: String
        let day: Date
    }

    static let settingsKey = "utils.clipboard.settings"

    init(clipboard: any ClipboardRepository, history: any ClipboardHistoryRepository, store: any KeyValueStore, activity: ActivityLog) {
        self.clipboard = clipboard
        self.history = history
        self.store = store
        self.activity = activity
        settings = store.decode(ClipboardSettings.self, forKey: Self.settingsKey) ?? .initial
    }

    var isRecording: Bool {
        recordTask != nil
    }

    var unpinnedCount: Int {
        items.count { $0.isPinned == false }
    }

    var skippedNotice: String? {
        ClipboardText.skipped(skipped)
    }

    // MARK: - Lifecycle

    func start() async {
        guard changesTask == nil else { return }
        observeChanges()
        guard settings.wasTurnedOn else { return }
        await load()
        updateRecording()
    }

    func turnOn() async {
        settings.wasTurnedOn = true
        settings.isRecording = true
        saveSettings()
        if changesTask == nil {
            observeChanges()
        }
        await load()
        updateRecording()
    }

    func setRecording(_ isOn: Bool) {
        guard settings.wasTurnedOn else { return }
        settings.isRecording = isOn
        saveSettings()
        updateRecording()
    }

    func shutdown() async {
        recordTask?.cancel()
        recordTask = nil
        await history.close()
    }

    // MARK: - Items

    func copy(_ id: ClipboardItem.ID) async -> Bool {
        guard let item = items.first(where: { $0.id == id }) else { return false }
        do {
            switch item.content {
            case .text(let text):
                try await clipboard.writeText(text)
            case .image:
                guard let file = await history.imageFile(for: id) else { throw ClipboardError.imageMissing }
                try await clipboard.writeImage(at: file)
            }
        } catch {
            activity.log(ClipboardText.copyFailed, detail: error.localizedDescription, outcome: .failure)
            return false
        }
        await history.moveToTop(id)
        return true
    }

    func pin(_ id: ClipboardItem.ID, name: String) async {
        await history.pin(id, name: name)
    }

    func unpin(_ id: ClipboardItem.ID) async {
        await history.unpin(id)
    }

    func delete(_ id: ClipboardItem.ID) async {
        await history.delete(id)
    }

    func clear() async {
        await history.clear()
    }

    func dismissSkipped() {
        dismissedSkipped = totalSkipped
        skipped = [:]
    }

    func sections(query: String, now: Date) -> [ClipboardSectionModel] {
        let calendar = Calendar.current
        let key = SectionKey(revision: revision, kind: kind, query: query, day: calendar.startOfDay(for: now))
        if let cachedSections, cachedSections.key == key {
            return cachedSections.sections
        }
        let sections = ClipboardSectionMapper.sections(items: items, kind: kind, query: query, now: now, calendar: calendar)
        cachedSections = (key, sections)
        return sections
    }

    func cachedThumbnail(for id: ClipboardItem.ID) -> NSImage? {
        thumbnails.image(for: id)
    }

    func thumbnail(for id: ClipboardItem.ID) async -> NSImage? {
        if let image = thumbnails.image(for: id) {
            return image
        }
        guard let data = await history.thumbnail(for: id), let image = NSImage(data: data) else { return nil }
        thumbnails.insert(image, for: id)
        return image
    }

    // MARK: - Settings

    func setKeepDays(_ days: Int) async {
        guard ClipboardStorage.keepDayChoices.contains(days), days != settings.storage.keepDays else { return }
        settings.storage.keepDays = days
        saveSettings()
        await history.setStorage(settings.storage)
    }

    func setMemoryOnly(_ isMemoryOnly: Bool) async {
        guard isMemoryOnly != settings.storage.isMemoryOnly else { return }
        settings.storage.isMemoryOnly = isMemoryOnly
        saveSettings()
        await history.setStorage(settings.storage)
    }

    func ignore(_ app: ClipboardSourceApp) {
        guard settings.ignoredAppIDs.contains(app.bundleID) == false else { return }
        settings.ignoredApps.append(app)
        saveSettings()
        restartRecording()
    }

    func stopIgnoring(_ bundleID: String) {
        guard settings.ignoredAppIDs.contains(bundleID) else { return }
        settings.ignoredApps.removeAll { $0.bundleID == bundleID }
        saveSettings()
        restartRecording()
    }

    func refreshRunningApps() async {
        runningApps = await clipboard.runningApps()
    }

    // MARK: - Private

    private func load() async {
        if case .unreadable(let message) = await history.load(storage: settings.storage) {
            activity.log(ClipboardText.readFailed, detail: message, outcome: .failure)
        }
        isLoaded = true
    }

    private func observeChanges() {
        let stream = history.changes()
        changesTask = Task { [weak self] in
            for await snapshot in stream {
                guard let self else { return }
                receive(snapshot)
            }
        }
    }

    private func receive(_ snapshot: ClipboardHistory) {
        if snapshot.items != items {
            items = snapshot.items
            revision += 1
            thumbnails.keep(Set(items.map(\.id)))
        }
        if snapshot.skipped != totalSkipped {
            totalSkipped = snapshot.skipped
            skipped = totalSkipped.reduce(into: [:]) { result, entry in
                let shown = entry.value - dismissedSkipped[entry.key, default: 0]
                if shown > 0 {
                    result[entry.key] = shown
                }
            }
        }
        if snapshot.failure != lastFailure {
            lastFailure = snapshot.failure
            if let failure = snapshot.failure {
                activity.log(ClipboardText.saveFailed, detail: failure, outcome: .failure)
            }
        }
    }

    private func updateRecording() {
        guard settings.recordsNow else {
            recordTask?.cancel()
            recordTask = nil
            return
        }
        guard recordTask == nil else { return }
        let ignoring = settings.ignoredAppIDs
        let captures = clipboard.captures(ignoring: ignoring)
        recordTask = Task { [history] in
            await history.record(captures, ignoring: ignoring)
        }
    }

    private func restartRecording() {
        recordTask?.cancel()
        recordTask = nil
        updateRecording()
    }

    private func saveSettings() {
        store.encode(settings, forKey: Self.settingsKey)
    }
}
