import Foundation

package struct AIActivity: Identifiable, Hashable, Sendable {
    package let id: String
    package var name: String
    package var provider: AIProvider
    package var folder: String
    package var state: AIActivityState
    package var isGuess: Bool
    package var turnStartedAt: Date?
    package var turnEndedAt: Date?
    package var turnDuration: TimeInterval?
    package var changedAt: Date
    package var processID: Int32?

    package init(
        id: String,
        name: String,
        provider: AIProvider,
        folder: String,
        state: AIActivityState,
        isGuess: Bool,
        turnStartedAt: Date?,
        turnEndedAt: Date?,
        turnDuration: TimeInterval?,
        changedAt: Date,
        processID: Int32?
    ) {
        self.id = id
        self.name = name
        self.provider = provider
        self.folder = folder
        self.state = state
        self.isGuess = isGuess
        self.turnStartedAt = turnStartedAt
        self.turnEndedAt = turnEndedAt
        self.turnDuration = turnDuration
        self.changedAt = changedAt
        self.processID = processID
    }

    package var folderName: String {
        (folder as NSString).lastPathComponent
    }
}
