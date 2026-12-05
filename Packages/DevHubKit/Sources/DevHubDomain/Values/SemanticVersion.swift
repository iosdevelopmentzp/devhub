import Foundation

package struct SemanticVersion: Comparable, Hashable, Sendable {
    package var major: Int
    package var minor: Int
    package var patch: Int
    package var preRelease: String?

    package init(major: Int, minor: Int, patch: Int, preRelease: String?) {
        self.major = major
        self.minor = minor
        self.patch = patch
        self.preRelease = preRelease
    }

    package init?(_ text: String) {
        guard let parsed = Self.parse(text) else { return nil }
        self = parsed.version
    }

    package static func < (lhs: SemanticVersion, rhs: SemanticVersion) -> Bool {
        let left = [lhs.major, lhs.minor, lhs.patch]
        let right = [rhs.major, rhs.minor, rhs.patch]
        guard left == right else { return left.lexicographicallyPrecedes(right) }
        switch (lhs.preRelease, rhs.preRelease) {
        case (nil, nil), (nil, _): return false
        case (_, nil): return true
        case (let left?, let right?): return left.compare(right, options: .numeric) == .orderedAscending
        }
    }

    package func satisfies(_ constraint: String) -> Bool? {
        let parts = constraint.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { $0.isEmpty == false }
        guard parts.isEmpty == false else { return true }
        var result = true
        for part in parts {
            guard let fits = fits(part) else { return nil }
            result = result && fits
        }
        return result
    }

    private func fits(_ part: String) -> Bool? {
        let operators = ["~>", ">=", "<=", "!=", "=", ">", "<"]
        let symbol = operators.first { part.hasPrefix($0) } ?? "="
        let text = part.hasPrefix(symbol) ? String(part.dropFirst(symbol.count)).trimmingCharacters(in: .whitespaces) : part
        guard let parsed = Self.parse(text) else { return nil }
        let bound = parsed.version
        switch symbol {
        case "~>": return self >= bound && self < Self.pessimisticUpperBound(bound, components: parsed.components)
        case ">=": return self >= bound
        case "<=": return self <= bound
        case "!=": return self != bound
        case ">": return self > bound
        case "<": return self < bound
        default: return self == bound
        }
    }

    private static func pessimisticUpperBound(_ version: SemanticVersion, components: Int) -> SemanticVersion {
        switch components {
        case 1, 2: SemanticVersion(major: version.major + 1, minor: 0, patch: 0, preRelease: nil)
        default: SemanticVersion(major: version.major, minor: version.minor + 1, patch: 0, preRelease: nil)
        }
    }

    private static func parse(_ text: String) -> (version: SemanticVersion, components: Int)? {
        var value = text.trimmingCharacters(in: .whitespaces)
        if value.first == "v" || value.first == "V" {
            value.removeFirst()
        }
        if let plus = value.firstIndex(of: "+") {
            value = String(value[..<plus])
        }
        var preRelease: String?
        if let dash = value.firstIndex(of: "-") {
            preRelease = String(value[value.index(after: dash)...])
            value = String(value[..<dash])
        }
        let numbers = value.split(separator: ".", omittingEmptySubsequences: false).map { Int($0) }
        guard (1...4).contains(numbers.count), numbers.allSatisfy({ $0 != nil }) else { return nil }
        let parts = numbers.compactMap { $0 }
        let version = SemanticVersion(major: parts[0], minor: parts.count > 1 ? parts[1] : 0, patch: parts.count > 2 ? parts[2] : 0, preRelease: preRelease)
        return (version, parts.count)
    }
}
