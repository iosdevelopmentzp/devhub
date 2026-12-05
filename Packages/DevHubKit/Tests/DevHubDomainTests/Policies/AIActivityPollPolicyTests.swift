import Foundation
import Testing
@testable import DevHubDomain

@Suite struct AIActivityPollPolicyTests {
    private typealias Fixture = AIActivityFixture

    @Test(arguments: [
        (AIActivityState.working, 2.0),
        (.needsPermission, 2.0),
        (.needsAnswer, 2.0),
        (.finished, 15.0),
        (.idle, 15.0),
        (.unknown, 15.0),
    ] as [(AIActivityState, TimeInterval)])
    func theStateOfASessionGivesTheInterval(state: AIActivityState, expected: TimeInterval) {
        var activity = Fixture.activity
        activity.state = state

        let interval = AIActivityPollPolicy.interval(activities: [activity], lastFileChange: nil, screen: .active, now: Fixture.at(0))

        #expect(interval == expected)
    }

    @Test(arguments: [(29 * 60.0, 2.0), (30 * 60.0, 15.0)])
    func aRecentFileChangeKeepsTheShortInterval(age: TimeInterval, expected: TimeInterval) {
        let interval = AIActivityPollPolicy.interval(activities: [], lastFileChange: Fixture.at(0), screen: .active, now: Fixture.at(age))

        #expect(interval == expected)
    }

    @Test func noSessionAndNoChangeIsTheLongInterval() {
        #expect(AIActivityPollPolicy.interval(activities: [], lastFileChange: nil, screen: .active, now: Fixture.at(0)) == 15)
    }

    @Test(arguments: [ScreenState.displayAsleep, .locked])
    func aSleepingDisplayOrALockedMacReadsNothing(screen: ScreenState) {
        #expect(AIActivityPollPolicy.interval(activities: [Fixture.activity], lastFileChange: Fixture.at(0), screen: screen, now: Fixture.at(0)) == nil)
    }

    @Test func theToleranceIsAFifthOfTheInterval() {
        #expect(AIActivityPollPolicy.tolerance(for: 2) == 0.4)
        #expect(AIActivityPollPolicy.tolerance(for: 15) == 3)
    }

    @Test func theFoldersAreScannedEveryFifteenSeconds() {
        #expect(AIActivityPollPolicy.needsRescan(lastScan: nil, now: Fixture.at(0)))
        #expect(AIActivityPollPolicy.needsRescan(lastScan: Fixture.at(0), now: Fixture.at(14)) == false)
        #expect(AIActivityPollPolicy.needsRescan(lastScan: Fixture.at(0), now: Fixture.at(15)))
    }

    @Test func aNewListWaitsUntilOneSecondAfterTheLastOne() {
        #expect(AIActivityPollPolicy.delayBeforeDelivery(lastDelivery: nil, now: Fixture.at(0)) == 0)
        #expect(AIActivityPollPolicy.delayBeforeDelivery(lastDelivery: Fixture.at(0), now: Fixture.at(0.25)) == 0.75)
        #expect(AIActivityPollPolicy.delayBeforeDelivery(lastDelivery: Fixture.at(0), now: Fixture.at(2)) == 0)
    }
}
