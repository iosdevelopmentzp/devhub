import Foundation
import DevHubDomain
import DevHubUI

enum AIActivitySessionMapper {
    static func missingSessions(from activities: [AIActivity], known sessions: [AISession]) -> [AISession] {
        let known = Set(sessions.map(\.id))
        return activities
            .filter { known.contains($0.id) == false && shows($0.state) }
            .map(session(for:))
    }

    static func session(for activity: AIActivity) -> AISession {
        AISession(
            id: activity.id,
            provider: activity.provider,
            title: activity.name.isEmpty ? activity.folderName : activity.name,
            lastPrompt: nil,
            cwd: activity.folder,
            gitBranch: nil,
            startedAt: activity.turnStartedAt,
            updatedAt: activity.changedAt,
            folderExists: true
        )
    }

    private static func shows(_ state: AIActivityState) -> Bool {
        state.isBusy || state == .finished
    }
}
