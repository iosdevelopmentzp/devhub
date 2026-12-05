import Foundation

package struct ClipboardStorage: Hashable, Codable, Sendable {
    package var keepDays: Int
    package var isMemoryOnly: Bool

    package init(keepDays: Int, isMemoryOnly: Bool) {
        self.keepDays = keepDays
        self.isMemoryOnly = isMemoryOnly
    }

    package static let standard = ClipboardStorage(keepDays: 7, isMemoryOnly: false)
    package static let keepDayChoices = [1, 7, 30]
}
