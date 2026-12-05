import Foundation

package struct AIActivityFacts: Hashable, Sendable {
    package var sessionID: String
    package var name: String
    package var provider: AIProvider
    package var folder: String
    package var processID: Int32?
    package var process: AIActivityProcess
    package var report: AIActivityReport?
    package var turn: AIActivityTurn
    package var updatedAt: Date

    package init(
        sessionID: String,
        name: String,
        provider: AIProvider,
        folder: String,
        processID: Int32?,
        process: AIActivityProcess,
        report: AIActivityReport?,
        turn: AIActivityTurn,
        updatedAt: Date
    ) {
        self.sessionID = sessionID
        self.name = name
        self.provider = provider
        self.folder = folder
        self.processID = processID
        self.process = process
        self.report = report
        self.turn = turn
        self.updatedAt = updatedAt
    }
}
