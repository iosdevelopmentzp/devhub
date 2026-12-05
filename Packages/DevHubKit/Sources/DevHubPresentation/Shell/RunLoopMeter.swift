#if DEBUG
import Foundation
import QuartzCore
import Synchronization

nonisolated final class RunLoopMeter: Sendable {
    struct Sample {
        var busy: CFTimeInterval
        var longest: CFTimeInterval
    }

    private struct State {
        var busy: CFTimeInterval = 0
        var longest: CFTimeInterval = 0
        var wake: CFTimeInterval = 0
        var isAwake = true
    }

    private let state = Mutex(State())

    init() {
        let activities = CFRunLoopActivity.afterWaiting.rawValue | CFRunLoopActivity.beforeWaiting.rawValue
        let observer = CFRunLoopObserverCreateWithHandler(nil, activities, true, CFIndex.max) { [weak self] _, activity in
            guard let self else { return }
            record(activity, at: CACurrentMediaTime())
        }
        CFRunLoopAddObserver(CFRunLoopGetMain(), observer, .commonModes)
    }

    @MainActor
    func measure(waiting: Duration, _ action: () -> Void) async -> Double {
        await sample(waiting: waiting, action).busy
    }

    @MainActor
    func sample(waiting: Duration, _ action: () -> Void) async -> Sample {
        state.withLock { $0 = State(wake: CACurrentMediaTime()) }
        action()
        try? await Task.sleep(for: waiting)
        return state.withLock { Sample(busy: $0.busy, longest: $0.longest) }
    }

    private func record(_ activity: CFRunLoopActivity, at now: CFTimeInterval) {
        state.withLock { state in
            if activity == .afterWaiting {
                state.wake = now
                state.isAwake = true
            } else if state.isAwake {
                state.busy += now - state.wake
                state.longest = max(state.longest, now - state.wake)
                state.isAwake = false
            }
        }
    }
}
#endif
