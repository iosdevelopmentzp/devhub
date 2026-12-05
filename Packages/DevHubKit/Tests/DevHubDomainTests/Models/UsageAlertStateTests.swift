import Foundation
import Testing
@testable import DevHubDomain

@Suite struct UsageAlertStateTests {
    @Test func theStateKeepsItsWindowsThroughJSON() throws {
        let state = UsageAlertState(windows: [
            UsageAlertState.key(provider: .claude, limitID: "five_hour"): UsageAlertState.Window(resetsAt: Date(timeIntervalSince1970: 1_800_000_000), sentStep: 95),
            UsageAlertState.key(provider: .copilot, limitID: "premium"): UsageAlertState.Window(resetsAt: nil, sentStep: nil)
        ])

        let decoded = try JSONDecoder().decode(UsageAlertState.self, from: JSONEncoder().encode(state))

        #expect(decoded == state)
        #expect(decoded.window(provider: .claude, limitID: "five_hour")?.sentStep == 95)
    }

    @Test func theKeyNamesTheProviderAndTheLimit() {
        #expect(UsageAlertState.key(provider: .copilot, limitID: "premium") == "copilot/premium")
    }
}
