import DevHubDomain
import Foundation

package final class SpyAIActivityRepository: AIActivityRepository, @unchecked Sendable {
    private let lock = NSLock()
    private var _activitiesCallCount = 0
    private var _openStreams = 0
    private var continuations: [AsyncStream<[AIActivity]>.Continuation] = []

    package init() {}

    package var activitiesCallCount: Int {
        lock.withLock { _activitiesCallCount }
    }

    package var openStreams: Int {
        lock.withLock { _openStreams }
    }

    package func activities() -> AsyncStream<[AIActivity]> {
        let (stream, continuation) = AsyncStream<[AIActivity]>.makeStream()
        continuation.onTermination = { [weak self] _ in
            guard let self else { return }
            lock.withLock { _openStreams -= 1 }
        }
        lock.withLock {
            _activitiesCallCount += 1
            _openStreams += 1
            continuations.append(continuation)
        }
        return stream
    }

    package func emit(_ activities: [AIActivity]) {
        lock.withLock { continuations }.forEach { $0.yield(activities) }
    }

    package func finish() {
        lock.withLock { continuations }.forEach { $0.finish() }
    }
}
