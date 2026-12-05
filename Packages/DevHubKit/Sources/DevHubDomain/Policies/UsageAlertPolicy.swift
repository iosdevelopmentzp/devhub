import Foundation

package enum UsageAlertPolicy {
    package struct Outcome: Hashable, Sendable {
        package var alerts: [UsageAlert]
        package var state: UsageAlertState
    }

    package static let steps = [80, 95]
    package static let resetTolerance: TimeInterval = 600

    package static func evaluate(_ limits: [UsageLimit], provider: UsageAlert.Provider, state: UsageAlertState, now: Date) -> Outcome {
        var alerts: [UsageAlert] = []
        var windows = state.windows
        for limit in limits {
            let key = UsageAlertState.key(provider: provider, limitID: limit.id)
            var window = windows[key] ?? UsageAlertState.Window(resetsAt: limit.resetsAt, sentStep: nil)
            if isNewWindow(window, for: limit) {
                if window.sentStep != nil, window.resetsAt != nil {
                    alerts.append(UsageAlert(provider: provider, limit: limit, kind: .refreshed))
                }
                window = UsageAlertState.Window(resetsAt: limit.resetsAt, sentStep: nil)
            }
            if limit.resetsAt == nil, let lowest = steps.first, percent(of: limit) < lowest {
                window.sentStep = nil
            }
            if let step = reachedStep(of: limit), step > (window.sentStep ?? 0) {
                alerts.append(UsageAlert(provider: provider, limit: limit, kind: .reached(step: step)))
                window.sentStep = step
            }
            windows[key] = window
        }
        let current = Set(limits.map { UsageAlertState.key(provider: provider, limitID: $0.id) })
        windows = windows.filter { key, window in
            belongs(key, to: provider) == false || current.contains(key) || keepsVanished(window, now: now)
        }
        return Outcome(alerts: alerts, state: UsageAlertState(windows: windows))
    }

    private static func isNewWindow(_ window: UsageAlertState.Window, for limit: UsageLimit) -> Bool {
        switch (window.resetsAt, limit.resetsAt) {
        case (nil, nil): false
        case let (old?, new?): abs(new.timeIntervalSince(old)) > resetTolerance
        default: true
        }
    }

    private static func reachedStep(of limit: UsageLimit) -> Int? {
        steps.last { percent(of: limit) >= $0 }
    }

    private static func percent(of limit: UsageLimit) -> Int {
        Int((limit.usedFraction * 100).rounded())
    }

    private static func belongs(_ key: String, to provider: UsageAlert.Provider) -> Bool {
        key.hasPrefix("\(provider.rawValue)/")
    }

    private static func keepsVanished(_ window: UsageAlertState.Window, now: Date) -> Bool {
        guard let resetsAt = window.resetsAt else { return false }
        return resetsAt > now
    }
}
