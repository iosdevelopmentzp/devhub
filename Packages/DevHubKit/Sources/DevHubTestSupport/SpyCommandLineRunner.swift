import DevHubDomain
import Foundation

package final class SpyCommandLineRunner: CommandLineRunning, @unchecked Sendable {
    private let lock = NSLock()
    private var _calls: [CommandLineRequest] = []
    private var _events: [CommandLineEvent] = [.exited(0)]
    private var _runError: (any Error)? = nil
    private var _holdsOpen = false
    private var _terminationCount = 0
    private var continuations: [AsyncThrowingStream<CommandLineEvent, any Error>.Continuation] = []

    package init() {}

    package var calls: [CommandLineRequest] {
        lock.withLock { _calls }
    }

    package var events: [CommandLineEvent] {
        get { lock.withLock { _events } }
        set { lock.withLock { _events = newValue } }
    }

    package var runError: (any Error)? {
        get { lock.withLock { _runError } }
        set { lock.withLock { _runError = newValue } }
    }

    package var holdsOpen: Bool {
        get { lock.withLock { _holdsOpen } }
        set { lock.withLock { _holdsOpen = newValue } }
    }

    package var terminationCount: Int {
        lock.withLock { _terminationCount }
    }

    package func run(_ request: CommandLineRequest) -> AsyncThrowingStream<CommandLineEvent, any Error> {
        let (stream, continuation) = AsyncThrowingStream<CommandLineEvent, any Error>.makeStream()
        continuation.onTermination = { [weak self] _ in
            guard let self else { return }
            lock.withLock { _terminationCount += 1 }
        }
        let (events, error, holdsOpen) = lock.withLock {
            _calls.append(request)
            continuations.append(continuation)
            return (_events, _runError, _holdsOpen)
        }
        events.forEach { continuation.yield($0) }
        guard holdsOpen == false else { return stream }
        continuation.finish(throwing: error)
        return stream
    }

    package func emit(_ event: CommandLineEvent) {
        lock.withLock { continuations }.forEach { $0.yield(event) }
    }

    package func finishAll() {
        lock.withLock { continuations }.forEach { $0.finish() }
    }
}
