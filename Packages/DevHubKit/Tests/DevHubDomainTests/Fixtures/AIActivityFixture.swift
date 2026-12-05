import Foundation
@testable import DevHubDomain

enum AIActivityFixture {
    static let start = Date(timeIntervalSince1970: 1_800_000_000)

    static let activity = AIActivity(
        id: "session-1",
        name: "ABC-123 short title",
        provider: .claude,
        folder: "/Users/alex/Projects/example-app",
        state: .working,
        isGuess: false,
        turnStartedAt: start,
        turnEndedAt: nil,
        turnDuration: nil,
        changedAt: start,
        processID: 4242
    )

    static func at(_ seconds: TimeInterval) -> Date {
        start.addingTimeInterval(seconds)
    }

    static func turn(_ records: [AIActivityRecord]) -> AIActivityTurn {
        records.reduce(AIActivityTurn()) { AIActivityPolicy.apply($1, to: $0) }
    }

    static func facts(_ records: [AIActivityRecord]) -> AIActivityFacts {
        AIActivityFacts(
            sessionID: "session-1",
            name: "ABC-123 short title",
            provider: .claude,
            folder: "/Users/alex/Projects/example-app",
            processID: 4242,
            process: .alive,
            report: nil,
            turn: turn(records),
            updatedAt: start
        )
    }

    static func report(_ status: AIActivityReport.Status, waitingFor: String?) -> AIActivityReport {
        AIActivityReport(status: status, waitingFor: waitingFor, changedAt: at(5))
    }
}
