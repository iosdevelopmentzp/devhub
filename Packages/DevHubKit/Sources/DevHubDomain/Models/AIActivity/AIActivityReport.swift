import Foundation

package struct AIActivityReport: Hashable, Sendable {
    package enum Status: Hashable, Sendable {
        case busy
        case idle
        case background
        case waiting
        case unrecognized(String)
    }

    package var status: Status
    package var waitingFor: String?
    package var changedAt: Date?

    package init(status: Status, waitingFor: String?, changedAt: Date?) {
        self.status = status
        self.waitingFor = waitingFor
        self.changedAt = changedAt
    }
}
