import Foundation
import Observation
import DevHubDomain

@MainActor
@Observable
final class KeepAwakeStore {
    private(set) var isActive = false
    private(set) var keepsDisplayOn: Bool
    private(set) var heldReason: KeepAwakeReason?

    @ObservationIgnored private let preventer: any SleepPreventing
    @ObservationIgnored private let activity: ActivityLog
    @ObservationIgnored private let store: any KeyValueStore
    @ObservationIgnored private var settings: SettingsStore?
    @ObservationIgnored private weak var ai: (any AIActivityLookup)?
    @ObservationIgnored private var wait: (@Sendable (Duration) async throws -> Void)?
    @ObservationIgnored private var subscription: SubscriptionToken?
    @ObservationIgnored private var buildIDs: Set<String> = []
    @ObservationIgnored private var testIDs: Set<Worktree.ID> = []
    @ObservationIgnored private var releaseTask: Task<Void, Never>?

    init(preventer: any SleepPreventing, activity: ActivityLog, store: any KeyValueStore) {
        self.preventer = preventer
        self.activity = activity
        self.store = store
        keepsDisplayOn = store.bool(forKey: Keys.keepsDisplayOn)
    }

    var isAwake: Bool {
        heldReason != nil
    }

    func connect(events: AppEvents, settings: SettingsStore, ai: any AIActivityLookup, wait: @escaping @Sendable (Duration) async throws -> Void) {
        self.settings = settings
        self.ai = ai
        self.wait = wait
        subscription = events.subscribe { [weak self] event in
            guard let self else { return }
            receive(event)
        }
        update(releasesAtOnce: false)
    }

    func toggle() {
        if isActive {
            turnOff()
        } else {
            turnOn()
        }
    }

    func toggleDisplay() {
        keepsDisplayOn.toggle()
        store.set(keepsDisplayOn, forKey: Keys.keepsDisplayOn)
        guard let reason = heldReason else { return }
        preventer.allowSleep()
        heldReason = nil
        hold(reason)
    }

    private func receive(_ event: AppEvent) {
        switch event {
        case .buildStarted(let id):
            buildIDs.insert(id)
        case .buildFinished(let id, _):
            buildIDs.remove(id)
        case .testRunChanged(let id, let isRunning):
            if isRunning {
                testIDs.insert(id)
            } else {
                testIDs.remove(id)
            }
        case .aiActivityChanged:
            break
        default:
            return
        }
        update(releasesAtOnce: false)
    }

    private func turnOn() {
        isActive = true
        update(releasesAtOnce: false)
        guard heldReason == .manual else { return }
        activity.log(onTitle, detail: onDetail, outcome: .info)
    }

    private func turnOff() {
        isActive = false
        update(releasesAtOnce: true)
        let detail = heldReason.map { "The Mac stays awake \(KeepAwakeReasonText.whileText($0))" } ?? "The Mac can sleep again"
        activity.log("Keep Mac awake: off", detail: detail, outcome: .info)
    }

    private func update(releasesAtOnce: Bool) {
        let allowed = settings.map { KeepAwakePolicy.allowedReasons($0.values) } ?? [.manual]
        let active = KeepAwakePolicy.activeReasons(
            isManualOn: isActive,
            isBuilding: buildIDs.isEmpty == false,
            isTesting: testIDs.isEmpty == false,
            aiStates: ai?.activities.map(\.state) ?? []
        )
        switch KeepAwakePolicy.decision(active: active, allowed: allowed) {
        case .hold(let reason):
            cancelRelease()
            hold(reason)
        case .release:
            release(atOnce: releasesAtOnce)
        }
    }

    private func hold(_ reason: KeepAwakeReason) {
        guard heldReason != reason else { return }
        if heldReason != nil {
            preventer.allowSleep()
            heldReason = nil
        }
        do {
            try preventer.preventSleep(reason: KeepAwakeReasonText.assertionName(reason, keepsDisplayOn: keepsDisplayOn), keepsDisplayOn: keepsDisplayOn)
            heldReason = reason
        } catch {
            if reason == .manual {
                isActive = false
            }
            activity.log("Could not keep the Mac awake", detail: error.localizedDescription, outcome: .failure)
        }
    }

    private func release(atOnce: Bool) {
        guard heldReason != nil else { return }
        guard atOnce == false, let wait else {
            cancelRelease()
            allowSleep()
            return
        }
        guard releaseTask == nil else { return }
        releaseTask = Task { [weak self, wait] in
            guard let self else { return }
            guard (try? await wait(KeepAwakePolicy.releaseDelay)) != nil, Task.isCancelled == false else { return }
            releaseTask = nil
            allowSleep()
        }
    }

    private func cancelRelease() {
        releaseTask?.cancel()
        releaseTask = nil
    }

    private func allowSleep() {
        preventer.allowSleep()
        heldReason = nil
    }

    private var onTitle: String {
        keepsDisplayOn ? "Keep Mac awake: on, display on" : "Keep Mac awake: on"
    }

    private var onDetail: String {
        guard keepsDisplayOn else { return "The Mac does not sleep until you turn this off or quit DevHub" }
        return "The Mac and the display do not sleep until you turn this off or quit DevHub. Closing the lid still puts the Mac to sleep"
    }

    private enum Keys {
        static let keepsDisplayOn = "keepAwake.keepsDisplayOn"
    }
}
