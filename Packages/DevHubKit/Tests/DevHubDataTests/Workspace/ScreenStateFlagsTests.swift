import DevHubDomain
import Testing
@testable import DevHubData

@Suite struct ScreenStateFlagsTests {
    @Test(arguments: [
        (false, false, false, ScreenState.active),
        (true, false, false, .displayAsleep),
        (false, true, false, .locked),
        (false, false, true, .locked),
        (true, true, false, .locked),
    ])
    func theFlagsGiveTheState(asleep: Bool, locked: Bool, inactive: Bool, expected: ScreenState) {
        let flags = ScreenStateFlags(isDisplayAsleep: asleep, isLocked: locked, isSessionInactive: inactive)

        #expect(flags.state == expected)
    }
}
