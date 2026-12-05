import Foundation
import DevHubDomain

final class ScreenStateObserver: @unchecked Sendable {
    private let lock = NSLock()
    private let continuation: AsyncStream<ScreenState>.Continuation
    private var flags = ScreenStateFlags()
    private var tokens: [(NotificationCenter, any NSObjectProtocol)] = []

    init(continuation: AsyncStream<ScreenState>.Continuation) {
        self.continuation = continuation
    }

    func add(_ center: NotificationCenter, _ name: Notification.Name, change: @escaping @Sendable (inout ScreenStateFlags) -> Void) {
        let token = center.addObserver(forName: name, object: nil, queue: nil) { [weak self] _ in
            guard let self else { return }
            update(change)
        }
        lock.withLock { tokens.append((center, token)) }
    }

    func removeAll() {
        let removed = lock.withLock {
            let current = tokens
            tokens = []
            return current
        }
        removed.forEach { $0.0.removeObserver($0.1) }
    }

    private func update(_ change: (inout ScreenStateFlags) -> Void) {
        let state: ScreenState? = lock.withLock {
            let before = flags.state
            change(&flags)
            return flags.state == before ? nil : flags.state
        }
        guard let state else { return }
        continuation.yield(state)
    }
}
