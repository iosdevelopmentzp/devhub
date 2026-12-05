import Foundation
import Testing
@testable import DevHubDomain

@Suite struct AIActivityPolicyTests {
    private typealias Fixture = AIActivityFixture

    // MARK: Records

    @Test func promptStartsARunningTurn() {
        let turn = Fixture.turn([.prompt(at: Fixture.at(0))])

        #expect(turn.isRunning)
        #expect(turn.startedAt == Fixture.at(0))
        #expect(turn.endedAt == nil)
    }

    @Test func toolResultClosesItsToolCall() {
        let open = Fixture.turn([.prompt(at: Fixture.at(0)), .toolCall(id: "a", name: "Bash", at: Fixture.at(1)), .toolCall(id: "b", name: "Read", at: Fixture.at(1))])
        let closed = AIActivityPolicy.apply(.toolResult(id: "a", at: Fixture.at(2)), to: open)

        #expect(open.openTools.map(\.id) == ["a", "b"])
        #expect(closed.openTools.map(\.id) == ["b"])
        #expect(closed.lastRecordAt == Fixture.at(2))
    }

    @Test func turnEndTakesTheDurationOfTheRecord() {
        let turn = Fixture.turn([.prompt(at: Fixture.at(0)), .toolCall(id: "a", name: "Bash", at: Fixture.at(1)), .turnEnd(at: Fixture.at(90), duration: 88)])

        #expect(turn.isRunning == false)
        #expect(turn.endedAt == Fixture.at(90))
        #expect(turn.duration == 88)
        #expect(turn.openTools.isEmpty)
    }

    @Test func turnEndWithoutADurationCountsFromThePrompt() {
        let turn = Fixture.turn([.prompt(at: Fixture.at(0)), .turnEnd(at: Fixture.at(75), duration: nil)])

        #expect(turn.duration == 75)
    }

    @Test func stepEndClosesTheTurnOnlyAfterAReply() {
        let afterTools = Fixture.turn([.prompt(at: Fixture.at(0)), .toolCall(id: "a", name: "bash", at: Fixture.at(1)), .toolResult(id: "a", at: Fixture.at(2)), .stepEnd(at: Fixture.at(3))])
        let afterReply = AIActivityPolicy.apply(.stepEnd(at: Fixture.at(9)), to: AIActivityPolicy.apply(.reply(at: Fixture.at(8)), to: afterTools))

        #expect(afterTools.isRunning)
        #expect(afterReply.isRunning == false)
        #expect(afterReply.endedAt == Fixture.at(9))
        #expect(afterReply.duration == 9)
    }

    @Test func interruptEndsTheTurnAsInterrupted() {
        let turn = Fixture.turn([.prompt(at: Fixture.at(0)), .toolCall(id: "a", name: "Bash", at: Fixture.at(1)), .interrupted(at: Fixture.at(4))])

        #expect(turn.isRunning == false)
        #expect(turn.wasInterrupted)
        #expect(turn.openTools.isEmpty)
    }

    @Test func permissionIsOpenUntilItIsAnswered() {
        let asked = Fixture.turn([.prompt(at: Fixture.at(0)), .permissionRequested(id: "r1", at: Fixture.at(2))])
        let answered = AIActivityPolicy.apply(.permissionAnswered(id: "r1", at: Fixture.at(5)), to: asked)

        #expect(asked.openPermissions == ["r1": Fixture.at(2)])
        #expect(answered.openPermissions.isEmpty)
    }

    @Test func activityAfterTheEndRunsTheTurnAgainWithTheSameStart() {
        let turn = Fixture.turn([.prompt(at: Fixture.at(0)), .turnEnd(at: Fixture.at(10), duration: 10), .toolCall(id: "a", name: "Bash", at: Fixture.at(12))])

        #expect(turn.isRunning)
        #expect(turn.startedAt == Fixture.at(0))
        #expect(turn.runningSince == Fixture.at(12))
        #expect(turn.endedAt == nil)
        #expect(turn.duration == nil)
    }

    @Test func shutdownClosesTheSessionAndAStartOpensIt() {
        let closed = Fixture.turn([.prompt(at: Fixture.at(0)), .shutdown(at: Fixture.at(3))])
        let resumed = AIActivityPolicy.apply(.sessionStart(at: Fixture.at(9)), to: closed)

        #expect(closed.isShutDown)
        #expect(closed.isRunning == false)
        #expect(resumed.isShutDown == false)
    }

    // MARK: Listing

    @Test func aSessionWhoseProcessIsGoneIsNotListed() {
        var facts = Fixture.facts([.prompt(at: Fixture.at(0))])
        facts.process = .gone

        #expect(AIActivityPolicy.activity(for: facts, now: Fixture.at(1)) == nil)
    }

    @Test func aSessionWithoutAKnownProcessLeavesTheListAfterAnHour() {
        var facts = Fixture.facts([.prompt(at: Fixture.at(0)), .turnEnd(at: Fixture.at(10), duration: 10)])
        facts.process = .unknown

        #expect(AIActivityPolicy.activity(for: facts, now: Fixture.at(10 + 3599)) != nil)
        #expect(AIActivityPolicy.activity(for: facts, now: Fixture.at(10 + 3600)) == nil)
    }

    @Test func aSessionThatShutDownIsNotListed() {
        var facts = Fixture.facts([.prompt(at: Fixture.at(0)), .shutdown(at: Fixture.at(3))])
        facts.process = .unknown

        #expect(AIActivityPolicy.activity(for: facts, now: Fixture.at(4)) == nil)
    }

    @Test func theActivityCarriesTheFactsOfTheSession() throws {
        let facts = Fixture.facts([.prompt(at: Fixture.at(0)), .turnEnd(at: Fixture.at(70), duration: 69)])

        let activity = try #require(AIActivityPolicy.activity(for: facts, now: Fixture.at(80)))

        #expect(activity.id == "session-1")
        #expect(activity.name == "ABC-123 short title")
        #expect(activity.provider == .claude)
        #expect(activity.folder == "/Users/alex/Projects/example-app")
        #expect(activity.turnStartedAt == Fixture.at(0))
        #expect(activity.turnEndedAt == Fixture.at(70))
        #expect(activity.turnDuration == 69)
        #expect(activity.processID == 4242)
    }

    // MARK: State from the status of Claude Code

    @Test(arguments: [
        (AIActivityReport.Status.busy, nil, AIActivityState.working),
        (.waiting, "permission prompt", .needsPermission),
        (.waiting, "sandbox request", .needsPermission),
        (.waiting, "worker request", .needsPermission),
        (.waiting, "goal proposal", .needsPermission),
        (.waiting, "input needed", .needsAnswer),
        (.waiting, "a new kind of wait", .unknown),
        (.waiting, nil, .unknown),
    ] as [(AIActivityReport.Status, String?, AIActivityState)])
    func reportedStatusGivesTheState(status: AIActivityReport.Status, waitingFor: String?, expected: AIActivityState) throws {
        var facts = Fixture.facts([.prompt(at: Fixture.at(0)), .toolCall(id: "a", name: "Bash", at: Fixture.at(1))])
        facts.report = Fixture.report(status, waitingFor: waitingFor)

        let activity = try #require(AIActivityPolicy.activity(for: facts, now: Fixture.at(60)))

        #expect(activity.state == expected)
        #expect(activity.isGuess == false)
        #expect(activity.changedAt == Fixture.at(5))
    }

    @Test func dialogOpenFollowsTheTranscript() throws {
        var facts = Fixture.facts([.prompt(at: Fixture.at(0))])
        facts.report = Fixture.report(.waiting, waitingFor: "dialog open")

        let activity = try #require(AIActivityPolicy.activity(for: facts, now: Fixture.at(60)))

        #expect(activity.state == .working)
    }

    @Test func idleAfterATurnIsFinishedForTenMinutesThenIdle() throws {
        var facts = Fixture.facts([.prompt(at: Fixture.at(0)), .reply(at: Fixture.at(60)), .turnEnd(at: Fixture.at(61), duration: 61)])
        facts.report = Fixture.report(.idle, waitingFor: nil)

        let soon = try #require(AIActivityPolicy.activity(for: facts, now: Fixture.at(61 + 599)))
        let later = try #require(AIActivityPolicy.activity(for: facts, now: Fixture.at(61 + 600)))

        #expect(soon.state == .finished)
        #expect(soon.changedAt == Fixture.at(61))
        #expect(later.state == .idle)
    }

    @Test func aBackgroundShellAfterATurnIsFinished() throws {
        var facts = Fixture.facts([.prompt(at: Fixture.at(0)), .turnEnd(at: Fixture.at(30), duration: 30)])
        facts.report = Fixture.report(.background, waitingFor: nil)

        let activity = try #require(AIActivityPolicy.activity(for: facts, now: Fixture.at(40)))

        #expect(activity.state == .finished)
    }

    @Test func idleAfterAnInterruptIsIdle() throws {
        var facts = Fixture.facts([.prompt(at: Fixture.at(0)), .interrupted(at: Fixture.at(20))])
        facts.report = Fixture.report(.idle, waitingFor: nil)

        let activity = try #require(AIActivityPolicy.activity(for: facts, now: Fixture.at(30)))

        #expect(activity.state == .idle)
    }

    @Test func idleWithoutAnEndedTurnIsIdle() throws {
        var facts = Fixture.facts([.prompt(at: Fixture.at(0))])
        facts.report = Fixture.report(.idle, waitingFor: nil)

        let activity = try #require(AIActivityPolicy.activity(for: facts, now: Fixture.at(30)))

        #expect(activity.state == .idle)
        #expect(activity.changedAt == Fixture.at(5))
    }

    @Test func anUnknownStatusFollowsTheTranscript() throws {
        var facts = Fixture.facts([.prompt(at: Fixture.at(0)), .toolCall(id: "q", name: "AskUserQuestion", at: Fixture.at(2))])
        facts.report = Fixture.report(.unrecognized("thinking"), waitingFor: nil)

        let activity = try #require(AIActivityPolicy.activity(for: facts, now: Fixture.at(30)))

        #expect(activity.state == .needsAnswer)
    }

    @Test func aBusyStatusMakesNoGuess() throws {
        var facts = Fixture.facts([.prompt(at: Fixture.at(0)), .toolCall(id: "a", name: "Bash", at: Fixture.at(1))])
        facts.report = Fixture.report(.busy, waitingFor: nil)

        let activity = try #require(AIActivityPolicy.activity(for: facts, now: Fixture.at(600)))

        #expect(activity.state == .working)
        #expect(activity.isGuess == false)
    }

    // MARK: State from the transcript

    @Test func noRecordIsUnknown() throws {
        let activity = try #require(AIActivityPolicy.activity(for: Fixture.facts([]), now: Fixture.at(1)))

        #expect(activity.state == .unknown)
    }

    @Test func aRunningTurnIsWorkingSinceItsStart() throws {
        let facts = Fixture.facts([.prompt(at: Fixture.at(0)), .toolCall(id: "a", name: "Bash", at: Fixture.at(3)), .toolResult(id: "a", at: Fixture.at(9))])

        let activity = try #require(AIActivityPolicy.activity(for: facts, now: Fixture.at(100)))

        #expect(activity.state == .working)
        #expect(activity.changedAt == Fixture.at(0))
        #expect(activity.turnEndedAt == nil)
    }

    @Test func anOpenPermissionRequestNeedsPermission() throws {
        var facts = Fixture.facts([.prompt(at: Fixture.at(0)), .toolCall(id: "a", name: "bash", at: Fixture.at(1)), .permissionRequested(id: "r1", at: Fixture.at(2))])
        facts.provider = .copilot
        facts.process = .unknown

        let activity = try #require(AIActivityPolicy.activity(for: facts, now: Fixture.at(3)))

        #expect(activity.state == .needsPermission)
        #expect(activity.isGuess == false)
        #expect(activity.changedAt == Fixture.at(2))
    }

    @Test(arguments: ["AskUserQuestion", "ExitPlanMode", "ask_user", "exit_plan_mode"])
    func anOpenQuestionToolNeedsAnAnswer(name: String) throws {
        let facts = Fixture.facts([.prompt(at: Fixture.at(0)), .toolCall(id: "q", name: name, at: Fixture.at(4))])

        let activity = try #require(AIActivityPolicy.activity(for: facts, now: Fixture.at(5)))

        #expect(activity.state == .needsAnswer)
        #expect(activity.changedAt == Fixture.at(4))
    }

    @Test func silenceAfterAToolCallIsAGuessAfterFifteenSeconds() throws {
        let facts = Fixture.facts([.prompt(at: Fixture.at(0)), .toolCall(id: "a", name: "Bash", at: Fixture.at(10))])

        let before = try #require(AIActivityPolicy.activity(for: facts, now: Fixture.at(24)))
        let after = try #require(AIActivityPolicy.activity(for: facts, now: Fixture.at(25)))

        #expect(before.state == .working)
        #expect(after.state == .needsPermission)
        #expect(after.isGuess)
        #expect(after.changedAt == Fixture.at(25))
    }

    @Test func silenceWithoutAToolCallIsNoGuess() throws {
        let facts = Fixture.facts([.prompt(at: Fixture.at(0))])

        let activity = try #require(AIActivityPolicy.activity(for: facts, now: Fixture.at(100)))

        #expect(activity.state == .working)
    }

    @Test func silenceWithoutAKnownProcessIsNoGuessAndClosesTheTurnAfterTenMinutes() throws {
        var facts = Fixture.facts([.prompt(at: Fixture.at(0)), .toolCall(id: "a", name: "bash", at: Fixture.at(10))])
        facts.process = .unknown

        let before = try #require(AIActivityPolicy.activity(for: facts, now: Fixture.at(10 + 599)))
        let after = try #require(AIActivityPolicy.activity(for: facts, now: Fixture.at(10 + 600)))

        #expect(before.state == .working)
        #expect(after.state == .idle)
    }

    @Test func anEndedTurnIsFinishedThenIdle() throws {
        let facts = Fixture.facts([.prompt(at: Fixture.at(0)), .turnEnd(at: Fixture.at(50), duration: 50)])

        let soon = try #require(AIActivityPolicy.activity(for: facts, now: Fixture.at(51)))
        let later = try #require(AIActivityPolicy.activity(for: facts, now: Fixture.at(50 + 600)))

        #expect(soon.state == .finished)
        #expect(later.state == .idle)
        #expect(later.changedAt == Fixture.at(50))
    }
}

