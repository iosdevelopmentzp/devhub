import DevHubDomain
import Foundation

enum AIActivityFixture {
    static let start = Date(timeIntervalSince1970: 1_000_000)

    static func activity(id: String, state: AIActivityState, provider: AIProvider = .claude, processID: Int32? = 4242) -> AIActivity {
        AIActivity(
            id: id,
            name: "Session \(id)",
            provider: provider,
            folder: "/Users/dev/Projects/example-app",
            state: state,
            isGuess: false,
            turnStartedAt: start,
            turnEndedAt: nil,
            turnDuration: nil,
            changedAt: start,
            processID: processID
        )
    }
}
