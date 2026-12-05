import Foundation

package enum AIActivityNoticePolicy {
    package static let finishedMinimum: TimeInterval = 60
    package static let limit = 3

    private struct Candidate {
        let key: String
        let notice: AIActivityNotice
        let needsUser: Bool
        let changedAt: Date
    }

    package static func notices(for activities: [AIActivity], memory: inout AIActivityNoticeMemory) -> [AIActivityNotice] {
        let candidates = activities.compactMap(candidate)
        let keys = Set(candidates.map(\.key))
        guard memory.hasRead else {
            memory = AIActivityNoticeMemory(hasRead: true, sentKeys: keys)
            return []
        }
        let sent = memory.sentKeys
        let fresh = candidates
            .filter { sent.contains($0.key) == false }
            .sorted { lhs, rhs in
                lhs.needsUser != rhs.needsUser ? lhs.needsUser : lhs.changedAt < rhs.changedAt
            }
        let listed = Set(activities.map(\.id))
        memory.sentKeys = sent.filter { listed.contains(sessionID(of: $0)) }.union(fresh.map(\.key))
        guard fresh.count > limit else { return fresh.map(\.notice) }
        return fresh.prefix(limit).map(\.notice) + [.more(count: fresh.count - limit)]
    }

    package static func finishedDuration(of activity: AIActivity) -> TimeInterval? {
        if let duration = activity.turnDuration {
            return duration
        }
        guard let start = activity.turnStartedAt, let end = activity.turnEndedAt else { return nil }
        return end.timeIntervalSince(start)
    }

    private static func candidate(_ activity: AIActivity) -> Candidate? {
        switch activity.state {
        case .needsPermission:
            Candidate(key: key(activity, "needs", activity.turnStartedAt ?? activity.changedAt), notice: .needsPermission(activity), needsUser: true, changedAt: activity.changedAt)
        case .needsAnswer:
            Candidate(key: key(activity, "needs", activity.turnStartedAt ?? activity.changedAt), notice: .needsAnswer(activity), needsUser: true, changedAt: activity.changedAt)
        case .finished:
            finishedCandidate(activity)
        case .working, .idle, .unknown:
            nil
        }
    }

    private static func finishedCandidate(_ activity: AIActivity) -> Candidate? {
        guard let end = activity.turnEndedAt, let duration = finishedDuration(of: activity), duration >= finishedMinimum else { return nil }
        return Candidate(key: key(activity, "finished", end), notice: .finished(activity), needsUser: false, changedAt: activity.changedAt)
    }

    private static func key(_ activity: AIActivity, _ kind: String, _ date: Date) -> String {
        "\(activity.id)|\(kind)|\(Int((date.timeIntervalSince1970 * 1000).rounded()))"
    }

    private static func sessionID(of key: String) -> String {
        String(key.prefix { $0 != "|" })
    }
}
