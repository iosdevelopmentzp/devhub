import Foundation
import DevHubDomain

enum AIActivityCopilotLineParser {
    static let events: Set<String> = [
        "user.message",
        "assistant.message",
        "assistant.turn_start",
        "assistant.turn_end",
        "tool.execution_start",
        "tool.execution_complete",
        "permission.requested",
        "permission.completed",
        "abort",
        "session.task_complete",
        "session.start",
        "session.resume",
        "session.shutdown",
    ]

    private static let prefix = Data(#"{"type":""#.utf8)

    static func records(from line: Data) -> [AIActivityRecord] {
        guard let event = eventName(in: line), events.contains(event),
              let object = try? JSONSerialization.jsonObject(with: AIActivityLineCompactor.prepared(line)) as? [String: Any],
              let at = (object["timestamp"] as? String).flatMap(ISO8601.date(from:)) else { return [] }
        let data = object["data"] as? [String: Any] ?? [:]
        guard let record = record(event: event, data: data, at: at) else { return [] }
        return [record]
    }

    static func eventName(in line: Data) -> String? {
        guard line.starts(with: prefix) else { return nil }
        let rest = line.dropFirst(prefix.count).prefix(64)
        guard let end = rest.firstIndex(of: UInt8(ascii: "\"")) else { return nil }
        return String(decoding: rest[rest.startIndex..<end], as: UTF8.self)
    }

    private static func record(event: String, data: [String: Any], at: Date) -> AIActivityRecord? {
        switch event {
        case "user.message":
            return .prompt(at: at)
        case "assistant.message":
            let requests = data["toolRequests"] as? [Any] ?? []
            return requests.isEmpty ? .reply(at: at) : .activity(at: at)
        case "assistant.turn_end":
            return .stepEnd(at: at)
        case "tool.execution_start":
            guard let id = data["toolCallId"] as? String, let name = data["toolName"] as? String else { return .activity(at: at) }
            return .toolCall(id: id, name: name, at: at)
        case "tool.execution_complete":
            guard let id = data["toolCallId"] as? String else { return .activity(at: at) }
            return .toolResult(id: id, at: at)
        case "permission.requested":
            guard let id = data["requestId"] as? String else { return .activity(at: at) }
            return .permissionRequested(id: id, at: at)
        case "permission.completed":
            guard let id = data["requestId"] as? String else { return .activity(at: at) }
            return .permissionAnswered(id: id, at: at)
        case "abort":
            return .interrupted(at: at)
        case "session.start", "session.resume":
            return .sessionStart(at: at)
        case "session.shutdown":
            return .shutdown(at: at)
        default:
            return .activity(at: at)
        }
    }
}
