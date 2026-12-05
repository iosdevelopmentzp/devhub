import Foundation
import DevHubDomain
import DevHubUI

enum PaletteHighlight {
    static func words(in query: String) -> [String] {
        query.split(whereSeparator: \.isWhitespace).map(String.init)
    }

    static func ranges(of words: [String], in title: String) -> [Range<String.Index>] {
        let found = words.compactMap { title.range(of: $0, options: .caseInsensitive) }
            .sorted { $0.lowerBound < $1.lowerBound }
        return found.reduce(into: []) { merged, range in
            guard let last = merged.last, range.lowerBound <= last.upperBound else {
                merged.append(range)
                return
            }
            merged[merged.count - 1] = last.lowerBound..<max(last.upperBound, range.upperBound)
        }
    }
}
