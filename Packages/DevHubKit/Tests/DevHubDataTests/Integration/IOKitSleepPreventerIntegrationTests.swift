import Foundation
import IOKit.pwr_mgt
import Testing
@testable import DevHubData

@Suite(.tags(.integration), .serialized) struct IOKitSleepPreventerIntegrationTests {
    @Test func displayModeHoldsADisplayAssertionUntilReleased() throws {
        let preventer = IOKitSleepPreventer()
        let reason = "DevHub test \(UUID().uuidString)"

        try preventer.preventSleep(reason: reason, keepsDisplayOn: true)
        let held = assertionTypes(named: reason)
        preventer.allowSleep()

        #expect(held == [kIOPMAssertionTypePreventUserIdleDisplaySleep])
        #expect(assertionTypes(named: reason).isEmpty)
    }

    @Test func systemModeHoldsASystemAssertion() throws {
        let preventer = IOKitSleepPreventer()
        let reason = "DevHub test \(UUID().uuidString)"

        try preventer.preventSleep(reason: reason, keepsDisplayOn: false)
        let held = assertionTypes(named: reason)
        preventer.allowSleep()

        #expect(held == [kIOPMAssertionTypePreventUserIdleSystemSleep])
    }

    private func assertionTypes(named name: String) -> [String] {
        var unmanaged: Unmanaged<CFDictionary>?
        guard IOPMCopyAssertionsByProcess(&unmanaged) == kIOReturnSuccess,
              let byProcess = unmanaged?.takeRetainedValue() as? [AnyHashable: [[String: Any]]] else { return [] }
        let pid = ProcessInfo.processInfo.processIdentifier
        let own = byProcess.first { ($0.key as? NSNumber)?.int32Value == pid }?.value ?? []
        return own
            .filter { $0[kIOPMAssertionNameKey] as? String == name }
            .compactMap { $0[kIOPMAssertionTypeKey] as? String }
    }
}
