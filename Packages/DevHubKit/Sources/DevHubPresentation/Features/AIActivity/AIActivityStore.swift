import Foundation
import Observation
import DevHubDomain
import DevHubUI

@MainActor
@Observable
final class AIActivityStore: AIActivityLookup {
    private(set) var activities: [AIActivity] = []
    private(set) var isTracking = false

    @ObservationIgnored private let repository: any AIActivityRepository
    @ObservationIgnored private let activity: ActivityLog
    @ObservationIgnored private let notifier: Notifier
    @ObservationIgnored private let events: AppEvents
    @ObservationIgnored private var watchTask: Task<Void, Never>?
    @ObservationIgnored private var memory = AIActivityNoticeMemory()

    init(repository: any AIActivityRepository, activity: ActivityLog, notifier: Notifier, events: AppEvents) {
        self.repository = repository
        self.activity = activity
        self.notifier = notifier
        self.events = events
    }

    var workingCount: Int {
        activities.count { $0.state == .working }
    }

    var waitingCount: Int {
        activities.count { $0.state.needsUser }
    }

    func activity(id: AIActivity.ID) -> AIActivity? {
        activities.first { $0.id == id }
    }

    func setTracking(_ enabled: Bool) {
        if enabled {
            start()
        } else {
            stop()
        }
    }

    func start() {
        guard watchTask == nil else { return }
        isTracking = true
        let stream = repository.activities()
        watchTask = Task { [weak self] in
            for await list in stream {
                guard let self else { return }
                receive(list)
            }
        }
    }

    func stop() {
        watchTask?.cancel()
        watchTask = nil
        isTracking = false
        memory = AIActivityNoticeMemory()
        update([])
    }

    private func receive(_ list: [AIActivity]) {
        let notices = AIActivityNoticePolicy.notices(for: list, memory: &memory)
        update(list)
        notices.map(AIActivityNoticeTextMapper.text).forEach(post)
    }

    private func update(_ list: [AIActivity]) {
        guard list != activities else { return }
        let working = workingCount
        let waiting = waitingCount
        activities = list
        guard workingCount != working || waitingCount != waiting else { return }
        events.post(.aiActivityChanged)
    }

    private func post(_ text: AIActivityNoticeText) {
        activity.log(text.title, detail: text.body, outcome: .info, kind: .aiSessions, target: .aiSessions)
        notifier.notify(.aiSessions, symbol: AIActivityNoticeTextMapper.symbol(for: text.style), title: text.title, body: text.body, target: .aiSessions)
    }
}
