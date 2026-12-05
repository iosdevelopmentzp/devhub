import Foundation
import Observation
import DevHubDomain

@MainActor
@Observable
final class KeepAwakeStore {
    private(set) var isActive = false
    private(set) var keepsDisplayOn: Bool

    @ObservationIgnored private let preventer: any SleepPreventing
    @ObservationIgnored private let activity: ActivityLog
    @ObservationIgnored private let store: any KeyValueStore

    init(preventer: any SleepPreventing, activity: ActivityLog, store: any KeyValueStore) {
        self.preventer = preventer
        self.activity = activity
        self.store = store
        keepsDisplayOn = store.bool(forKey: Keys.keepsDisplayOn)
    }

    func toggle() {
        if isActive {
            stop()
        } else {
            start()
        }
    }

    func toggleDisplay() {
        keepsDisplayOn.toggle()
        store.set(keepsDisplayOn, forKey: Keys.keepsDisplayOn)
        guard isActive else { return }
        preventer.allowSleep()
        isActive = false
        start()
    }

    private func start() {
        do {
            try preventer.preventSleep(reason: reason, keepsDisplayOn: keepsDisplayOn)
            isActive = true
            activity.log(onTitle, detail: onDetail, outcome: .info)
        } catch {
            activity.log("Could not keep the Mac awake", detail: error.localizedDescription, outcome: .failure)
        }
    }

    private func stop() {
        preventer.allowSleep()
        isActive = false
        activity.log("Keep Mac awake: off", detail: "The Mac can sleep again", outcome: .info)
    }

    private var reason: String {
        keepsDisplayOn ? "DevHub: Keep Mac awake with the display on" : "DevHub: Keep Mac awake"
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
