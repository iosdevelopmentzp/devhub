import Foundation
import DevHubDomain

enum ProjectDependencyPodfileScanner {
    static func targets(_ text: String) -> [ProjectDependencyPodfileTarget] {
        var stack: [String?] = []
        var order: [String] = []
        var pods: [String: [String]] = [:]
        for raw in text.split(whereSeparator: \.isNewline) {
            let line = withoutComment(String(raw)).trimmingCharacters(in: .whitespaces)
            guard line.isEmpty == false else { continue }
            if let name = quoted(after: #/^(abstract_)?target\s+/#, in: line) {
                stack.append(name)
                if order.contains(name) == false {
                    order.append(name)
                }
            } else if line == "end" {
                _ = stack.popLast()
            } else if let pod = quoted(after: #/^pod\s+/#, in: line) {
                let target = stack.compactMap { $0 }.last ?? ""
                if order.contains(target) == false {
                    order.append(target)
                }
                pods[target, default: []].append(pod)
            } else if opensBlock(line) {
                stack.append(nil)
            }
        }
        return order.map { ProjectDependencyPodfileTarget(name: $0, pods: pods[$0] ?? []) }
    }

    private static func quoted(after prefix: some RegexComponent, in line: String) -> String? {
        guard let match = line.prefixMatch(of: prefix) else { return nil }
        let rest = line[match.range.upperBound...]
        guard let quote = rest.first, quote == "'" || quote == "\"" else { return nil }
        let body = rest.dropFirst()
        guard let close = body.firstIndex(of: quote) else { return nil }
        return String(body[..<close])
    }

    private static func opensBlock(_ line: String) -> Bool {
        line.hasSuffix(" do") || line.contains(#/\sdo\s*\|[^|]*\|$/#)
            || ["if ", "unless ", "def ", "case ", "while ", "until ", "begin"].contains { line.hasPrefix($0) }
    }

    private static func withoutComment(_ line: String) -> String {
        var inQuote: Character?
        for index in line.indices {
            let character = line[index]
            if let open = inQuote {
                if character == open {
                    inQuote = nil
                }
            } else if character == "'" || character == "\"" {
                inQuote = character
            } else if character == "#" {
                return String(line[..<index])
            }
        }
        return line
    }
}
