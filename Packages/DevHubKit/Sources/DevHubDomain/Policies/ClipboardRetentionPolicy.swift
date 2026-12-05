import Foundation

package enum ClipboardRetentionPolicy {
    private static let day: TimeInterval = 86_400

    package static func retained(_ items: [ClipboardItem], limits: ClipboardLimits, keepDays: Int, now: Date) -> [ClipboardItem] {
        let oldest = now.addingTimeInterval(-TimeInterval(keepDays) * day)
        var counts: [ClipboardKind: Int] = [:]
        return ordered(items).filter { item in
            guard item.isPinned == false else { return true }
            guard item.copiedAt >= oldest, item.byteCount <= limits.maxBytes(for: item.kind) else { return false }
            let count = counts[item.kind, default: 0]
            guard count < limits.maxCount(for: item.kind) else { return false }
            counts[item.kind] = count + 1
            return true
        }
    }

    package static func ordered(_ items: [ClipboardItem]) -> [ClipboardItem] {
        items.sorted { $0.copiedAt != $1.copiedAt ? $0.copiedAt > $1.copiedAt : $0.id < $1.id }
    }
}
