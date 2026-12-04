import Foundation
import DevHubDomain

enum ShebangParser {
    static func interpreter(in head: String) -> [String]? {
        guard let line = head.components(separatedBy: .newlines).first, line.hasPrefix("#!") else { return nil }
        let words = line.dropFirst(2).split(whereSeparator: { $0 == " " || $0 == "\t" }).map(String.init)
        guard let executable = words.first, executable.hasPrefix("/") else { return nil }
        return words
    }
}
