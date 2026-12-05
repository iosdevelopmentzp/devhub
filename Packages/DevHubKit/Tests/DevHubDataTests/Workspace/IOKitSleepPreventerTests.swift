import Foundation
import IOKit.pwr_mgt
import Testing
@testable import DevHubData

@Suite struct IOKitSleepPreventerTests {
    @Test func systemModeUsesTheSystemSleepAssertion() {
        #expect(IOKitSleepPreventer.assertionType(keepsDisplayOn: false) as String == kIOPMAssertionTypePreventUserIdleSystemSleep)
    }

    @Test func displayModeUsesTheDisplaySleepAssertion() {
        #expect(IOKitSleepPreventer.assertionType(keepsDisplayOn: true) as String == kIOPMAssertionTypePreventUserIdleDisplaySleep)
    }
}
