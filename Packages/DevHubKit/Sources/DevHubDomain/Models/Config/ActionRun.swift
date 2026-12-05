import Foundation

package enum ActionRun: Hashable, Sendable, Codable {
    case script(String)
    case command([String])
    case terminal(String)
    case open(String)
    case copy(String, open: String?)
    case ai(String, tool: AIProvider?)

    private enum CodingKeys: String, CodingKey {
        case script, command, terminal, open, copy, ai, tool
    }

    package init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let value = try container.decodeIfPresent(String.self, forKey: .script) {
            self = .script(value)
        } else if let value = try container.decodeIfPresent([String].self, forKey: .command) {
            self = .command(value)
        } else if let value = try container.decodeIfPresent(String.self, forKey: .terminal) {
            self = .terminal(value)
        } else if let value = try container.decodeIfPresent(String.self, forKey: .copy) {
            self = .copy(value, open: try container.decodeIfPresent(String.self, forKey: .open))
        } else if let value = try container.decodeIfPresent(String.self, forKey: .open) {
            self = .open(value)
        } else if let value = try container.decodeIfPresent(String.self, forKey: .ai) {
            self = .ai(value, tool: try container.decodeIfPresent(AIProvider.self, forKey: .tool))
        } else {
            throw DecodingError.dataCorrupted(
                DecodingError.Context(codingPath: decoder.codingPath, debugDescription: "run needs one of script, command, terminal, open, copy or ai.")
            )
        }
    }

    package func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case let .script(value): try container.encode(value, forKey: .script)
        case let .command(value): try container.encode(value, forKey: .command)
        case let .terminal(value): try container.encode(value, forKey: .terminal)
        case let .open(value): try container.encode(value, forKey: .open)
        case let .copy(value, open):
            try container.encode(value, forKey: .copy)
            try container.encodeIfPresent(open, forKey: .open)
        case let .ai(value, tool):
            try container.encode(value, forKey: .ai)
            try container.encodeIfPresent(tool, forKey: .tool)
        }
    }

    package var copyTemplate: String? {
        guard case let .copy(text, _) = self else { return nil }
        return text
    }
}
