import Foundation
import Testing
@testable import DevHubDomain

@Suite struct AIActivityNoticePolicyTests {
    private typealias Fixture = AIActivityFixture

    @Test func theFirstReadSendsNothingAndRemembersWhatItSaw() {
        var memory = AIActivityNoticeMemory()

        let first = AIActivityNoticePolicy.notices(for: [waiting("a")], memory: &memory)
        let second = AIActivityNoticePolicy.notices(for: [waiting("a")], memory: &memory)

        #expect(first.isEmpty)
        #expect(second.isEmpty)
        #expect(memory.hasRead)
    }

    @Test func aSessionThatStartsToWaitIsSentOnce() {
        var memory = primed([working("a")])

        let first = AIActivityNoticePolicy.notices(for: [waiting("a")], memory: &memory)
        let second = AIActivityNoticePolicy.notices(for: [waiting("a")], memory: &memory)

        #expect(first == [.needsPermission(waiting("a"))])
        #expect(second.isEmpty)
    }

    @Test func aQuestionIsSentAsAQuestion() {
        var memory = primed([])
        var asking = waiting("a")
        asking.state = .needsAnswer

        #expect(AIActivityNoticePolicy.notices(for: [asking], memory: &memory) == [.needsAnswer(asking)])
    }

    @Test func aSecondWaitInTheSameTurnIsNotSent() {
        var memory = primed([])
        _ = AIActivityNoticePolicy.notices(for: [waiting("a")], memory: &memory)
        _ = AIActivityNoticePolicy.notices(for: [working("a")], memory: &memory)
        var asking = waiting("a")
        asking.state = .needsAnswer
        asking.changedAt = Fixture.at(40)

        #expect(AIActivityNoticePolicy.notices(for: [asking], memory: &memory).isEmpty)
    }

    @Test func aWaitInANewTurnIsSent() {
        var memory = primed([])
        _ = AIActivityNoticePolicy.notices(for: [waiting("a")], memory: &memory)
        var next = waiting("a")
        next.turnStartedAt = Fixture.at(300)

        #expect(AIActivityNoticePolicy.notices(for: [next], memory: &memory) == [.needsPermission(next)])
    }

    @Test func aGuessIsSentLikeAPermission() {
        var memory = primed([])
        var guess = waiting("a")
        guess.isGuess = true

        #expect(AIActivityNoticePolicy.notices(for: [guess], memory: &memory) == [.needsPermission(guess)])
    }

    @Test(arguments: [(59.0, false), (60.0, true), (61.0, true)])
    func aFinishedTurnIsSentFromSixtySeconds(duration: TimeInterval, isSent: Bool) {
        var memory = primed([working("a")])
        let done = finished("a", duration: duration)

        let notices = AIActivityNoticePolicy.notices(for: [done], memory: &memory)

        #expect(notices == (isSent ? [.finished(done)] : []))
    }

    @Test func aFinishedTurnWithoutADurationCountsFromItsStart() {
        var memory = primed([])
        var done = finished("a", duration: 0)
        done.turnDuration = nil
        done.turnStartedAt = Fixture.at(0)
        done.turnEndedAt = Fixture.at(90)

        #expect(AIActivityNoticePolicy.notices(for: [done], memory: &memory) == [.finished(done)])
    }

    @Test func aFinishedTurnWithoutAnyTimeIsNotSent() {
        var memory = primed([])
        var done = finished("a", duration: 0)
        done.turnDuration = nil
        done.turnStartedAt = nil

        #expect(AIActivityNoticePolicy.notices(for: [done], memory: &memory).isEmpty)
    }

    @Test func aFinishedTurnIsSentOnce() {
        var memory = primed([])
        let done = finished("a", duration: 120)
        _ = AIActivityNoticePolicy.notices(for: [done], memory: &memory)

        #expect(AIActivityNoticePolicy.notices(for: [done], memory: &memory).isEmpty)
    }

    @Test func moreThanThreeGiveThreeAndASummaryWithTheWaitingFirst() {
        var memory = primed([])
        let list = [finished("a", duration: 120), finished("b", duration: 120), waiting("c"), finished("d", duration: 120), waiting("e")]

        let notices = AIActivityNoticePolicy.notices(for: list, memory: &memory)

        #expect(notices.count == 4)
        #expect(Array(notices.prefix(2)) == [.needsPermission(waiting("c")), .needsPermission(waiting("e"))])
        #expect(notices.last == .more(count: 2))
    }

    @Test func workingAndIdleSessionsAreNotSent() {
        var memory = primed([])
        var idle = working("b")
        idle.state = .idle

        #expect(AIActivityNoticePolicy.notices(for: [working("a"), idle], memory: &memory).isEmpty)
    }

    @Test func theMemoryForgetsSessionsThatLeftTheList() {
        var memory = primed([])
        _ = AIActivityNoticePolicy.notices(for: [waiting("a"), waiting("b")], memory: &memory)

        _ = AIActivityNoticePolicy.notices(for: [waiting("b")], memory: &memory)

        #expect(memory.sentKeys.allSatisfy { $0.hasPrefix("b|") })
        #expect(memory.sentKeys.count == 1)
    }

    private func primed(_ activities: [AIActivity]) -> AIActivityNoticeMemory {
        var memory = AIActivityNoticeMemory()
        _ = AIActivityNoticePolicy.notices(for: activities, memory: &memory)
        return memory
    }

    private func working(_ id: String) -> AIActivity {
        AIActivity(
            id: id,
            name: "ABC-123 short title",
            provider: .claude,
            folder: "/Users/alex/Projects/example-app",
            state: .working,
            isGuess: false,
            turnStartedAt: Fixture.at(0),
            turnEndedAt: nil,
            turnDuration: nil,
            changedAt: Fixture.at(0),
            processID: 4242
        )
    }

    private func waiting(_ id: String) -> AIActivity {
        var activity = working(id)
        activity.state = .needsPermission
        activity.changedAt = Fixture.at(20)
        return activity
    }

    private func finished(_ id: String, duration: TimeInterval) -> AIActivity {
        var activity = working(id)
        activity.state = .finished
        activity.turnEndedAt = Fixture.at(duration)
        activity.turnDuration = duration
        activity.changedAt = Fixture.at(duration)
        return activity
    }
}
