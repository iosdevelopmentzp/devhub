import Foundation

package enum AILaunchRecordPolicy {
    package static let limit = 100

    package static func appending(_ record: AILaunchRecord, to records: [AILaunchRecord]) -> [AILaunchRecord] {
        let all = [record] + records.filter { $0.id != record.id }
        var kept: [String: Int] = [:]
        return all.filter { item in
            let count = kept[item.projectPath, default: 0]
            guard count < limit else { return false }
            kept[item.projectPath] = count + 1
            return true
        }
    }

    package static func current(touchpoint: AILaunchTouchpoint, problemKey: String, projectPath: String, in records: [AILaunchRecord]) -> AILaunchRecord? {
        records.first { $0.projectPath == projectPath && $0.touchpoint == touchpoint && $0.problemKey == problemKey && $0.sessionID != nil }
    }

    package static func earlier(touchpoint: AILaunchTouchpoint, problemKey: String, projectPath: String, in records: [AILaunchRecord]) -> AILaunchRecord? {
        records.first { $0.projectPath == projectPath && $0.touchpoint == touchpoint && $0.problemKey != problemKey && $0.sessionID != nil }
    }
}
