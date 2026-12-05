import Foundation

final class ClipboardWriteMarks: @unchecked Sendable {
    private let lock = NSLock()
    private var counts: Set<Int> = []

    func insert(_ count: Int) {
        lock.withLock { _ = counts.insert(count) }
    }

    func take(_ count: Int) -> Bool {
        lock.withLock { counts.remove(count) != nil }
    }
}
