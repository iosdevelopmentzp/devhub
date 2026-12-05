import Foundation
import DevHubDomain

enum HomebrewListParser {

    static func versions(_ text: String) -> [(name: String, version: String)] {
        text.split(separator: "\n").compactMap { line in
            let parts = line.split(separator: " ")
            guard let name = parts.first else { return nil }
            return (String(name), parts.count > 1 ? String(parts[parts.count - 1]) : "")
        }
    }

    static func names(_ text: String) -> Set<String> {
        Set(text.split(separator: "\n").map { shortName(String($0).trimmed) }.filter { $0.isEmpty == false })
    }

    static func shortName(_ name: String) -> String {
        name.split(separator: "/").last.map(String.init) ?? name
    }
}
