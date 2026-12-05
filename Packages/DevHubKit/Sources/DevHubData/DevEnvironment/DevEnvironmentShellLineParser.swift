import Foundation
import DevHubDomain

enum DevEnvironmentShellLineParser {
    private static let source = regex(#"(?:^|[;&|]\s*|\s)(?:source|\.)\s+(["']?)([^\s;"'&|]+)\1"#)
    private static let pathAssignment = regex(#"(?:^|[\s;])(?:export\s+|typeset\s+(?:-x\s+)?)?PATH=("[^"]*"|'[^']*'|[^\s;]*)"#)
    private static let pathArray = regex(#"(?:^|[\s;])path\+?=(\([^)]*\)|"[^"]*"|'[^']*'|[^\s;]*)"#)
    private static let brewShellenv = regex(#"([^\s"'$()]+)/bin/brew\s+shellenv"#)
    private static let pathTool = regex(#"\bpath_helper\b|\bbrew\s+shellenv\b|\beval\b.*\b(?:init|activate|env)\b"#)

    static func shellLines(_ text: String, home: String) -> [DevEnvironmentShellLine] {
        lines(of: text).compactMap { number, line in
            guard let kind = kind(of: line, home: home) else { return nil }
            return DevEnvironmentShellLine(number: number, text: LogRedactor.redact(line), kind: kind)
        }
    }

    static func pathListLines(_ text: String) -> [DevEnvironmentShellLine] {
        lines(of: text).map { number, line in
            DevEnvironmentShellLine(number: number, text: LogRedactor.redact(line), kind: .path(folders: [line]))
        }
    }

    static func kind(of line: String, home: String) -> DevEnvironmentShellLine.Kind? {
        if let file = firstMatch(source, in: line, group: 2) {
            return .source(file: expand(file, home: home))
        }
        if let value = firstMatch(pathAssignment, in: line, group: 1) {
            return .path(folders: folders(in: unquoted(value), separator: ":", home: home))
        }
        if let value = firstMatch(pathArray, in: line, group: 1) {
            let inner = value.hasPrefix("(") ? String(value.dropFirst().dropLast()) : unquoted(value)
            return .path(folders: folders(in: inner, separator: " ", home: home))
        }
        if let prefix = firstMatch(brewShellenv, in: line, group: 1) {
            return .path(folders: [prefix + "/bin", prefix + "/sbin"])
        }
        if firstMatch(pathTool, in: line, group: 0) != nil {
            return .path(folders: [])
        }
        return nil
    }

    private static func lines(of text: String) -> [(Int, String)] {
        text.split(separator: "\n", omittingEmptySubsequences: false).enumerated().compactMap { index, raw in
            let line = raw.trimmingCharacters(in: .whitespaces)
            guard line.isEmpty == false, line.hasPrefix("#") == false else { return nil }
            return (index + 1, line)
        }
    }

    private static func folders(in value: String, separator: Character, home: String) -> [String] {
        value.split(separator: separator)
            .map { unquoted(String($0).trimmingCharacters(in: .whitespaces)) }
            .map { expand($0, home: home) }
            .filter { $0.isEmpty == false && $0.contains("$") == false }
    }

    private static func expand(_ value: String, home: String) -> String {
        var value = unquoted(value)
        for variable in ["${HOME}", "$HOME"] {
            value = value.replacingOccurrences(of: variable, with: home)
        }
        if value == "~" {
            return home
        }
        if value.hasPrefix("~/") {
            return home + value.dropFirst()
        }
        return value
    }

    private static func unquoted(_ value: String) -> String {
        value.trimmingCharacters(in: CharacterSet(charactersIn: "\"'"))
    }

    private static func firstMatch(_ regex: NSRegularExpression, in line: String, group: Int) -> String? {
        let range = NSRange(line.startIndex..., in: line)
        guard let match = regex.firstMatch(in: line, range: range), let found = Range(match.range(at: group), in: line) else { return nil }
        return String(line[found])
    }

    private static func regex(_ pattern: String) -> NSRegularExpression {
        do {
            return try NSRegularExpression(pattern: pattern)
        } catch {
            preconditionFailure("Bad pattern \(pattern)")
        }
    }
}
