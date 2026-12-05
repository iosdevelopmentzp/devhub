import Foundation
import DevHubDomain

extension MockData {
    package static let aiActivities: [AIActivity] = [
        AIActivity(
            id: "6e5462e5-bfaa-4bf3-bb37-74efa955acb4",
            name: "ABC-2395 age verification alert",
            provider: .claude,
            folder: "/Users/dev/Documents/Projects/example-app/.worktrees/ABC-2395-age-verification-alert",
            state: .needsPermission,
            isGuess: false,
            turnStartedAt: ago(minutes: 6),
            turnEndedAt: nil,
            turnDuration: nil,
            changedAt: ago(minutes: 1),
            processID: 4242
        ),
        AIActivity(
            id: "9b1f0e7a-2c4d-4f6a-8e3b-5d7c9a1b3e5f",
            name: "Split the run bar into smaller views",
            provider: .copilot,
            folder: "/Users/dev/Documents/Projects/DevHub",
            state: .working,
            isGuess: false,
            turnStartedAt: ago(minutes: 3),
            turnEndedAt: nil,
            turnDuration: nil,
            changedAt: ago(minutes: 3),
            processID: nil
        ),
    ]
}
