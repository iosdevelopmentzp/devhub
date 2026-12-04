import Foundation
import DevHubDomain

final class OutputChunker: @unchecked Sendable {
    private let interval: Duration
    private let emit: @Sendable ([String]) -> Void
    private let lock = NSLock()
    private var pending: [String] = []
    private var isScheduled = false

    init(interval: Duration, emit: @escaping @Sendable ([String]) -> Void) {
        self.interval = interval
        self.emit = emit
    }

    func add(_ line: String) {
        let schedules: Bool = lock.withLock {
            pending.append(line)
            guard isScheduled == false else { return false }
            isScheduled = true
            return true
        }
        guard schedules else { return }
        let seconds = Double(interval.components.seconds) + Double(interval.components.attoseconds) / 1e18
        DispatchQueue.global().asyncAfter(deadline: .now() + seconds) { [self] in flush() }
    }

    func flush() {
        let lines: [String] = lock.withLock {
            defer {
                pending = []
                isScheduled = false
            }
            return pending
        }
        guard lines.isEmpty == false else { return }
        emit(lines)
    }
}
