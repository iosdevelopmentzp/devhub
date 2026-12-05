import DevHubDomain
import Foundation

enum AIActivitySample {
    static let start = Date(timeIntervalSince1970: 1_800_000_000)

    static let working = AIActivity(
        id: "3f6c2a1e-8b4d-4c7a-9e2f-1a5b7c9d0e21",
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

    static var waiting: AIActivity {
        var activity = working
        activity.state = .needsPermission
        activity.changedAt = start.addingTimeInterval(20)
        return activity
    }

    static var finished: AIActivity {
        var activity = working
        activity.state = .finished
        activity.turnEndedAt = start.addingTimeInterval(240)
        activity.turnDuration = 240
        activity.changedAt = start.addingTimeInterval(240)
        return activity
    }

    static let copilot = AIActivity(
        id: "7a1d9e44-2c3b-4f5e-8a6b-0c1d2e3f4a5b",
        name: "example-app",
        provider: .copilot,
        folder: "/Users/alex/Projects/example-app",
        state: .working,
        isGuess: false,
        turnStartedAt: start,
        turnEndedAt: nil,
        turnDuration: nil,
        changedAt: start,
        processID: nil
    )
}
