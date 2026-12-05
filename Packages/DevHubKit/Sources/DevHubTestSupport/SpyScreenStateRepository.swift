import DevHubDomain
import Foundation

package final class SpyScreenStateRepository: ScreenStateRepository, @unchecked Sendable {
    private let lock = NSLock()
    private var _statesCallCount = 0
    private var continuations: [AsyncStream<ScreenState>.Continuation] = []

    package init() {}

    package var statesCallCount: Int {
        lock.withLock { _statesCallCount }
    }

    package func states() -> AsyncStream<ScreenState> {
        let (stream, continuation) = AsyncStream<ScreenState>.makeStream()
        lock.withLock {
            _statesCallCount += 1
            continuations.append(continuation)
        }
        return stream
    }

    package func emit(_ state: ScreenState) {
        lock.withLock { continuations }.forEach { $0.yield(state) }
    }
}
