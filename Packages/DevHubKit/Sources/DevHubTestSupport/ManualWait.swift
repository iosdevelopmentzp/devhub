import Foundation
import Synchronization

package final class ManualWait: Sendable {
    private struct State {
        var durations: [Duration] = []
        var waiters: [UUID: CheckedContinuation<Void, any Error>] = [:]
    }

    private let state = Mutex(State())

    package init() {}

    package var durations: [Duration] {
        state.withLock { $0.durations }
    }

    package var pendingCount: Int {
        state.withLock { $0.waiters.count }
    }

    package func wait(_ duration: Duration) async throws {
        let id = UUID()
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, any Error>) in
                let isCancelled = state.withLock { state in
                    state.durations.append(duration)
                    guard Task.isCancelled == false else { return true }
                    state.waiters[id] = continuation
                    return false
                }
                guard isCancelled else { return }
                continuation.resume(throwing: CancellationError())
            }
        } onCancel: {
            let waiter = state.withLock { $0.waiters.removeValue(forKey: id) }
            waiter?.resume(throwing: CancellationError())
        }
    }

    package func resumeAll() {
        let waiters = state.withLock { state in
            defer { state.waiters = [:] }
            return Array(state.waiters.values)
        }
        for waiter in waiters {
            waiter.resume()
        }
    }
}
