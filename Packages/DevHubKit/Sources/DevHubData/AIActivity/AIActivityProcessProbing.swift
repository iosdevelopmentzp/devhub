import Foundation
import DevHubDomain

protocol AIActivityProcessProbing: Sendable {
    func isRunning(_ processID: Int32, startedAt expected: Date?) -> Bool
}
