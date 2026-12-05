import AppKit
import Foundation
import DevHubDomain

struct SystemScreenStateRepository: ScreenStateRepository {
    private static let lockedName = Notification.Name("com.apple.screenIsLocked")
    private static let unlockedName = Notification.Name("com.apple.screenIsUnlocked")

    func states() -> AsyncStream<ScreenState> {
        AsyncStream(bufferingPolicy: .bufferingNewest(4)) { continuation in
            let observer = ScreenStateObserver(continuation: continuation)
            let workspace = NSWorkspace.shared.notificationCenter
            let distributed = DistributedNotificationCenter.default()
            observer.add(workspace, NSWorkspace.screensDidSleepNotification) { $0.isDisplayAsleep = true }
            observer.add(workspace, NSWorkspace.screensDidWakeNotification) { $0.isDisplayAsleep = false }
            observer.add(workspace, NSWorkspace.sessionDidResignActiveNotification) { $0.isSessionInactive = true }
            observer.add(workspace, NSWorkspace.sessionDidBecomeActiveNotification) { $0.isSessionInactive = false }
            observer.add(distributed, Self.lockedName) { $0.isLocked = true }
            observer.add(distributed, Self.unlockedName) { $0.isLocked = false }
            continuation.onTermination = { _ in observer.removeAll() }
        }
    }
}
