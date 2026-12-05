import DevHubDomain
import Foundation

package final class SpyClipboardRepository: ClipboardRepository, @unchecked Sendable {
    package enum Call: Hashable {
        case captures(ignoring: Set<String>)
        case writeText(String)
        case writeImage(URL)
        case runningApps
    }

    private let lock = NSLock()
    private var _calls: [Call] = []
    private var _openStreams = 0
    private var _error: (any Error)?
    private var _apps: [ClipboardSourceApp] = []
    private var continuations: [AsyncStream<ClipboardCapture>.Continuation] = []

    package init() {}

    package var calls: [Call] {
        lock.withLock { _calls }
    }

    package var openStreams: Int {
        lock.withLock { _openStreams }
    }

    package var error: (any Error)? {
        get { lock.withLock { _error } }
        set { lock.withLock { _error = newValue } }
    }

    package var apps: [ClipboardSourceApp] {
        get { lock.withLock { _apps } }
        set { lock.withLock { _apps = newValue } }
    }

    package func captures(ignoring appIDs: Set<String>) -> AsyncStream<ClipboardCapture> {
        let (stream, continuation) = AsyncStream<ClipboardCapture>.makeStream()
        continuation.onTermination = { [weak self] _ in
            guard let self else { return }
            lock.withLock { _openStreams -= 1 }
        }
        lock.withLock {
            _calls.append(.captures(ignoring: appIDs))
            _openStreams += 1
            continuations.append(continuation)
        }
        return stream
    }

    package func writeText(_ text: String) async throws {
        try record(.writeText(text))
    }

    package func writeImage(at url: URL) async throws {
        try record(.writeImage(url))
    }

    package func runningApps() async -> [ClipboardSourceApp] {
        lock.withLock {
            _calls.append(.runningApps)
            return _apps
        }
    }

    package func emit(_ capture: ClipboardCapture) {
        lock.withLock { continuations }.forEach { $0.yield(capture) }
    }

    private func record(_ call: Call) throws {
        try lock.withLock {
            _calls.append(call)
            if let _error { throw _error }
        }
    }
}
