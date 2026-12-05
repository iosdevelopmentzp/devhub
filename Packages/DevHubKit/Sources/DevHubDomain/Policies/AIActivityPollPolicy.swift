import Foundation

package enum AIActivityPollPolicy {
    package static let busyInterval: TimeInterval = 2
    package static let quietInterval: TimeInterval = 15
    package static let recentChange: TimeInterval = 30 * 60
    package static let toleranceShare = 0.2
    package static let rescanInterval: TimeInterval = 15
    package static let minimumGap: TimeInterval = 1

    package static func interval(activities: [AIActivity], lastFileChange: Date?, screen: ScreenState, now: Date) -> TimeInterval? {
        guard screen.allowsReads else { return nil }
        if activities.contains(where: \.state.isBusy) {
            return busyInterval
        }
        if let lastFileChange, now.timeIntervalSince(lastFileChange) < recentChange {
            return busyInterval
        }
        return quietInterval
    }

    package static func tolerance(for interval: TimeInterval) -> TimeInterval {
        interval * toleranceShare
    }

    package static func needsRescan(lastScan: Date?, now: Date) -> Bool {
        guard let lastScan else { return true }
        return now.timeIntervalSince(lastScan) >= rescanInterval
    }

    package static func delayBeforeDelivery(lastDelivery: Date?, now: Date) -> TimeInterval {
        guard let lastDelivery else { return 0 }
        return max(0, minimumGap - now.timeIntervalSince(lastDelivery))
    }
}
