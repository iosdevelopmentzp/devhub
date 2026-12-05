import Foundation
import Testing
@testable import DevHubDomain

@Suite struct UsageAlertPolicyTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private var reset: Date {
        now.addingTimeInterval(7_200)
    }

    private func session(_ percent: Double, resetsAt: Date?) -> UsageLimit {
        UsageLimit(id: "five_hour", title: "Session", usedFraction: percent / 100, resetsAt: resetsAt)
    }

    private func run(_ percents: [Double], resetsAt: Date? = nil) -> [UsageAlert.Kind] {
        var state = UsageAlertState()
        var kinds: [UsageAlert.Kind] = []
        for percent in percents {
            let outcome = UsageAlertPolicy.evaluate([session(percent, resetsAt: resetsAt ?? reset)], provider: .claude, state: state, now: now)
            kinds += outcome.alerts.map(\.kind)
            state = outcome.state
        }
        return kinds
    }

    @Test(arguments: [
        ([79.0, 80.0], [UsageAlert.Kind.reached(step: 80)]),
        ([80.0, 85.0], [.reached(step: 80)]),
        ([85.0, 96.0], [.reached(step: 80), .reached(step: 95)]),
        ([50.0, 97.0], [.reached(step: 95)]),
        ([79.0], []),
        ([79.6], [.reached(step: 80)]),
        ([96.0, 98.0, 100.0], [.reached(step: 95)])
    ])
    func eachStepAlertsOncePerWindow(percents: [Double], expected: [UsageAlert.Kind]) {
        #expect(run(percents) == expected)
    }

    @Test func aNewWindowGivesRefreshedOnce() {
        let first = UsageAlertPolicy.evaluate([session(85, resetsAt: reset)], provider: .claude, state: UsageAlertState(), now: now)
        let later = now.addingTimeInterval(7_300)
        let next = later.addingTimeInterval(18_000)

        let second = UsageAlertPolicy.evaluate([session(3, resetsAt: next)], provider: .claude, state: first.state, now: later)
        let third = UsageAlertPolicy.evaluate([session(5, resetsAt: next)], provider: .claude, state: second.state, now: later)

        #expect(second.alerts.map(\.kind) == [.refreshed])
        #expect(third.alerts.isEmpty)
    }

    @Test func aWindowWithoutResetTimeAfterTheEndGivesRefreshed() {
        let first = UsageAlertPolicy.evaluate([session(85, resetsAt: reset)], provider: .claude, state: UsageAlertState(), now: now)

        let second = UsageAlertPolicy.evaluate([session(0, resetsAt: nil)], provider: .claude, state: first.state, now: now.addingTimeInterval(7_300))

        #expect(second.alerts.map(\.kind) == [.refreshed])
    }

    @Test func noRefreshedWithoutAnAlertInTheWindowThatEnded() {
        let first = UsageAlertPolicy.evaluate([session(60, resetsAt: reset)], provider: .claude, state: UsageAlertState(), now: now)

        let second = UsageAlertPolicy.evaluate([session(2, resetsAt: reset.addingTimeInterval(18_000))], provider: .claude, state: first.state, now: now.addingTimeInterval(7_300))

        #expect(second.alerts.isEmpty)
    }

    @Test func aSmallShiftOfTheResetTimeIsTheSameWindow() {
        let first = UsageAlertPolicy.evaluate([session(85, resetsAt: reset)], provider: .claude, state: UsageAlertState(), now: now)

        let second = UsageAlertPolicy.evaluate([session(86, resetsAt: reset.addingTimeInterval(1))], provider: .claude, state: first.state, now: now)

        #expect(second.alerts.isEmpty)
    }

    @Test func aLimitWithoutResetTimeGetsAlertsButNoRefreshed() {
        let none = Date?.none
        var state = UsageAlertState()
        var kinds: [UsageAlert.Kind] = []
        for percent in [85.0, 90.0, 40.0, 82.0] {
            let outcome = UsageAlertPolicy.evaluate([session(percent, resetsAt: none)], provider: .copilot, state: state, now: now)
            kinds += outcome.alerts.map(\.kind)
            state = outcome.state
        }

        #expect(kinds == [.reached(step: 80), .reached(step: 80)])
    }

    @Test func twoProvidersAreCountedApart() {
        let claude = UsageAlertPolicy.evaluate([session(85, resetsAt: reset)], provider: .claude, state: UsageAlertState(), now: now)

        let copilot = UsageAlertPolicy.evaluate([session(85, resetsAt: reset)], provider: .copilot, state: claude.state, now: now)

        #expect(copilot.alerts.map(\.provider) == [.copilot])
        #expect(copilot.state.window(provider: .claude, limitID: "five_hour")?.sentStep == 80)
        #expect(copilot.state.window(provider: .copilot, limitID: "five_hour")?.sentStep == 80)
    }

    @Test func theStateAfterARestartRepeatsNoAlert() throws {
        let first = UsageAlertPolicy.evaluate([session(85, resetsAt: reset)], provider: .claude, state: UsageAlertState(), now: now)
        let restored = try JSONDecoder().decode(UsageAlertState.self, from: JSONEncoder().encode(first.state))

        let second = UsageAlertPolicy.evaluate([session(85, resetsAt: reset)], provider: .claude, state: restored, now: now)

        #expect(second.alerts.isEmpty)
    }

    @Test func aLimitThatVanishedIsKeptUntilItsResetTime() {
        let first = UsageAlertPolicy.evaluate([session(85, resetsAt: reset)], provider: .claude, state: UsageAlertState(), now: now)

        let before = UsageAlertPolicy.evaluate([], provider: .claude, state: first.state, now: now)
        let after = UsageAlertPolicy.evaluate([], provider: .claude, state: first.state, now: reset.addingTimeInterval(1))

        #expect(before.state == first.state)
        #expect(after.state.windows.isEmpty)
    }

    @Test func theOtherProviderIsNotTouched() {
        let claude = UsageAlertPolicy.evaluate([session(85, resetsAt: reset)], provider: .claude, state: UsageAlertState(), now: now)

        let copilot = UsageAlertPolicy.evaluate([], provider: .copilot, state: claude.state, now: reset.addingTimeInterval(1))

        #expect(copilot.state == claude.state)
    }
}
