import Foundation
import DevHubDomain
import IOKit.pwr_mgt

final class IOKitSleepPreventer: SleepPreventing, @unchecked Sendable {
    private let lock = NSLock()
    private var assertionID: IOPMAssertionID?

    func preventSleep(reason: String, keepsDisplayOn: Bool) throws {
        try lock.withLock {
            guard assertionID == nil else { return }
            var id = IOPMAssertionID(0)
            let result = IOPMAssertionCreateWithName(
                Self.assertionType(keepsDisplayOn: keepsDisplayOn),
                IOPMAssertionLevel(kIOPMAssertionLevelOn),
                reason as CFString,
                &id
            )
            guard result == kIOReturnSuccess else {
                throw SleepPreventionError.assertionFailed(result)
            }
            assertionID = id
        }
    }

    func allowSleep() {
        lock.withLock {
            guard let assertionID else { return }
            IOPMAssertionRelease(assertionID)
            self.assertionID = nil
        }
    }

    static func assertionType(keepsDisplayOn: Bool) -> CFString {
        guard keepsDisplayOn else { return kIOPMAssertionTypePreventUserIdleSystemSleep as CFString }
        return kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString
    }
}
