import Foundation
import DevHubDomain

enum AIActivityClaudeLineParser {
    private static let needles = ["user", "assistant", "system", "attachment", "progress"].map { Data(#""type":"\#($0)""#.utf8) }
    private static let quietPrefixes = ["<local-command-", "<command-name>", "<command-message>", "<bash-input>", "<bash-stdout>", "<bash-stderr>"]
    private static let interruptPrefix = "[Request interrupted"

    static func records(from line: Data) -> [AIActivityRecord] {
        let prepared = AIActivityLineCompactor.prepared(line)
        guard needles.contains(where: { prepared.range(of: $0) != nil }),
              let object = try? JSONSerialization.jsonObject(with: prepared) as? [String: Any],
              let type = object["type"] as? String,
              let at = (object["timestamp"] as? String).flatMap(ISO8601.date(from:)) else { return [] }
        if object["isSidechain"] as? Bool == true {
            return [.activity(at: at)]
        }
        let message = object["message"] as? [String: Any]
        switch type {
        case "user":
            return user(message, isMeta: object["isMeta"] as? Bool == true, at: at)
        case "assistant":
            return assistant(message, at: at)
        case "system":
            guard object["subtype"] as? String == "turn_duration" else { return [.activity(at: at)] }
            let duration = (object["durationMs"] as? NSNumber).map { $0.doubleValue / 1000 }
            return [.turnEnd(at: at, duration: duration)]
        case "attachment", "progress":
            return [.activity(at: at)]
        default:
            return []
        }
    }

    private static func user(_ message: [String: Any]?, isMeta: Bool, at: Date) -> [AIActivityRecord] {
        guard isMeta == false, let content = message?["content"] else { return [.activity(at: at)] }
        if let text = content as? String {
            return [prompt(texts: [text], at: at)]
        }
        let blocks = (content as? [[String: Any]]) ?? []
        let results = blocks
            .filter { $0["type"] as? String == "tool_result" }
            .compactMap { $0["tool_use_id"] as? String }
            .map { AIActivityRecord.toolResult(id: $0, at: at) }
        let texts = blocks.filter { $0["type"] as? String == "text" }.compactMap { $0["text"] as? String }
        if texts.contains(where: { $0.hasPrefix(interruptPrefix) }) {
            return results + [.interrupted(at: at)]
        }
        guard results.isEmpty else { return results }
        guard blocks.isEmpty == false else { return [.activity(at: at)] }
        return [prompt(texts: texts, at: at)]
    }

    private static func prompt(texts: [String], at: Date) -> AIActivityRecord {
        if texts.contains(where: { $0.hasPrefix(interruptPrefix) }) {
            return .interrupted(at: at)
        }
        let isQuiet = texts.isEmpty == false && texts.allSatisfy { text in quietPrefixes.contains { text.hasPrefix($0) } }
        return isQuiet ? .activity(at: at) : .prompt(at: at)
    }

    private static func assistant(_ message: [String: Any]?, at: Date) -> [AIActivityRecord] {
        let blocks = (message?["content"] as? [[String: Any]]) ?? []
        let calls = blocks
            .filter { $0["type"] as? String == "tool_use" }
            .compactMap { block -> AIActivityRecord? in
                guard let id = block["id"] as? String, let name = block["name"] as? String else { return nil }
                return .toolCall(id: id, name: name, at: at)
            }
        let endsTurn = message?["stop_reason"] as? String == "end_turn"
        if calls.isEmpty == false {
            return calls
        }
        return [endsTurn ? .reply(at: at) : .activity(at: at)]
    }
}
