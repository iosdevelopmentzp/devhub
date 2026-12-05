import Foundation

nonisolated package enum AvatarAppearance {
    package static let palette: [Tint] = [.blue, .green, .purple, .indigo, .teal, .pink]

    private static let offsetBasis: UInt64 = 0xcbf2_9ce4_8422_2325
    private static let prime: UInt64 = 0x0000_0100_0000_01b3

    package static func tint(for name: String) -> Tint {
        palette[Int(hash(of: name) % UInt64(palette.count))]
    }

    package static func initials(for name: String) -> String {
        let letters = name
            .split { $0.isWhitespace || $0 == "." || $0 == "-" || $0 == "_" }
            .compactMap { word in word.first { $0.isLetter || $0.isNumber } }
        guard let first = letters.first else { return "?" }
        guard letters.count > 1 else { return String(first).uppercased() }
        return (String(first) + String(letters[1])).uppercased()
    }

    package static func hash(of name: String) -> UInt64 {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .utf8
            .reduce(offsetBasis) { ($0 ^ UInt64($1)) &* prime }
    }
}
