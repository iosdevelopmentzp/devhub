import Foundation
import DevHubDomain

extension MockData {
    package static let aiActivities: [AIActivity] = [
        AIActivity(
            id: "3f6c2a1e-8b4d-4c7a-9e2f-1a5b7c9d0e21",
            name: "ABC-123 short title",
            provider: .claude,
            folder: "/Users/alex/Projects/example-app/.worktrees/feature/ABC-123-short-title",
            state: .needsPermission,
            isGuess: false,
            turnStartedAt: ago(minutes: 6),
            turnEndedAt: nil,
            turnDuration: nil,
            changedAt: ago(minutes: 1),
            processID: 4242
        ),
        AIActivity(
            id: "7a1d9e44-2c3b-4f5e-8a6b-0c1d2e3f4a5b",
            name: "example-app",
            provider: .copilot,
            folder: "/Users/alex/Projects/example-app",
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
