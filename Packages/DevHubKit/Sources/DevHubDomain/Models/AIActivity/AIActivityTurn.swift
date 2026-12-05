import Foundation

package struct AIActivityTurn: Hashable, Sendable {
    package var startedAt: Date? = nil
    package var endedAt: Date? = nil
    package var duration: TimeInterval? = nil
    package var openTools: [AIActivityTool] = []
    package var openPermissions: [String: Date] = [:]
    package var isRunning = false
    package var runningSince: Date? = nil
    package var hasReplied = false
    package var wasInterrupted = false
    package var isShutDown = false
    package var lastRecordAt: Date? = nil

    package init(
        startedAt: Date? = nil,
        endedAt: Date? = nil,
        duration: TimeInterval? = nil,
        openTools: [AIActivityTool] = [],
        openPermissions: [String: Date] = [:],
        isRunning: Bool = false,
        runningSince: Date? = nil,
        hasReplied: Bool = false,
        wasInterrupted: Bool = false,
        isShutDown: Bool = false,
        lastRecordAt: Date? = nil
    ) {
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.duration = duration
        self.openTools = openTools
        self.openPermissions = openPermissions
        self.isRunning = isRunning
        self.runningSince = runningSince
        self.hasReplied = hasReplied
        self.wasInterrupted = wasInterrupted
        self.isShutDown = isShutDown
        self.lastRecordAt = lastRecordAt
    }
}
