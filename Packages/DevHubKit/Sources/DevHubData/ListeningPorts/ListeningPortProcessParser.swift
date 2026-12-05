import Foundation
import DevHubDomain

enum ListeningPortProcessParser {
    struct Entry: Hashable, Sendable {
        let startTime: Date?
        let command: String
    }

    private static let dateFieldCount = 5

    static func parse(_ output: String, timeZone: TimeZone) -> [Int32: Entry] {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone
        formatter.dateFormat = "EEE MMM d HH:mm:ss yyyy"
        var processes: [Int32: Entry] = [:]
        for line in output.split(whereSeparator: \.isNewline) {
            var rest = Substring(line)
            guard let pidText = nextWord(&rest), let pid = Int32(pidText) else { continue }
            var dateWords: [Substring] = []
            while dateWords.count < dateFieldCount, let word = nextWord(&rest) {
                dateWords.append(word)
            }
            let command = rest.trimmingCharacters(in: .whitespaces)
            guard dateWords.count == dateFieldCount, command.isEmpty == false else { continue }
            let date = formatter.date(from: dateWords.joined(separator: " "))
            processes[pid] = Entry(startTime: date, command: command)
        }
        return processes
    }

    private static func nextWord(_ text: inout Substring) -> Substring? {
        text = text.drop { $0 == " " || $0 == "\t" }
        guard text.isEmpty == false else { return nil }
        let end = text.firstIndex { $0 == " " || $0 == "\t" } ?? text.endIndex
        let word = text[..<end]
        text = text[end...]
        return word
    }
}
