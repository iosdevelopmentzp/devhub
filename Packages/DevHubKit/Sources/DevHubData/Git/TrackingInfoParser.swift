import Foundation
import DevHubDomain

enum TrackingInfoParser {
    struct Tracking: Sendable {
        var upstream: String?
        var isGone: Bool
        var ahead: Int
        var behind: Int
        var aheadOfBase: Int? = nil
        var behindBase: Int? = nil
    }

    static func tracking(upstream: String, track: String) -> Tracking {
        Tracking(
            upstream: upstream.isEmpty ? nil : upstream,
            isGone: track == "gone",
            ahead: count(after: "ahead ", in: track),
            behind: count(after: "behind ", in: track)
        )
    }

    static func parse(_ output: String) -> [String: Tracking] {
        var result: [String: Tracking] = [:]
        for line in output.split(separator: "\n") {
            let fields = line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
            guard fields.count == 3 || fields.count == 4 else { continue }
            var info = tracking(upstream: fields[1], track: fields[2])
            if fields.count == 4 {
                let distance = baseDistance(fields[3])
                info.aheadOfBase = distance?.ahead
                info.behindBase = distance?.behind
            }
            result[fields[0]] = info
        }
        return result
    }

    static func baseDistance(_ text: String) -> (ahead: Int, behind: Int)? {
        let counts = text.split(whereSeparator: { $0 == " " || $0 == "\t" || $0 == "\n" }).compactMap { Int($0) }
        guard counts.count == 2 else { return nil }
        return (counts[0], counts[1])
    }

    static func count(after label: String, in track: String) -> Int {
        guard let range = track.range(of: label) else { return 0 }
        return Int(track[range.upperBound...].prefix { $0.isNumber }) ?? 0
    }
}
