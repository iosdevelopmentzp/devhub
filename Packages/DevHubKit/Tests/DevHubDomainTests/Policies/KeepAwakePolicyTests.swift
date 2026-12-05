import Foundation
import Testing
@testable import DevHubDomain

@Suite struct KeepAwakePolicyTests {
    struct Row: Sendable, CustomTestStringConvertible {
        let name: String
        let active: Set<KeepAwakeReason>
        let allowed: Set<KeepAwakeReason>
        let decision: KeepAwakePolicy.Decision

        var testDescription: String { name }
    }

    static let all = Set(KeepAwakeReason.allCases)

    static let rows: [Row] = [
        Row(name: "nothing runs", active: [], allowed: all, decision: .release),
        Row(name: "the switch by hand", active: [.manual], allowed: all, decision: .hold(.manual)),
        Row(name: "a build", active: [.build], allowed: all, decision: .hold(.build)),
        Row(name: "a test run", active: [.tests], allowed: all, decision: .hold(.tests)),
        Row(name: "an AI session", active: [.aiSession], allowed: all, decision: .hold(.aiSession)),
        Row(name: "the switch comes first", active: [.aiSession, .build, .manual], allowed: all, decision: .hold(.manual)),
        Row(name: "a build comes before tests", active: [.tests, .build], allowed: all, decision: .hold(.build)),
        Row(name: "tests come before an AI session", active: [.aiSession, .tests], allowed: all, decision: .hold(.tests)),
        Row(name: "a build that is off", active: [.build], allowed: [.manual], decision: .release),
        Row(name: "the next allowed reason", active: [.build, .aiSession], allowed: [.manual, .aiSession], decision: .hold(.aiSession)),
    ]

    @Test(arguments: rows)
    func decision(_ row: Row) {
        #expect(KeepAwakePolicy.decision(active: row.active, allowed: row.allowed) == row.decision)
    }

    @Test func everyReasonIsAllowedByDefault() {
        #expect(KeepAwakePolicy.allowedReasons(AppSettings()) == Self.all)
    }

    @Test func eachSettingTurnsOffItsReasonOnly() {
        #expect(KeepAwakePolicy.allowedReasons(AppSettings(keepsAwakeDuringBuilds: false)) == [.manual, .tests, .aiSession])
        #expect(KeepAwakePolicy.allowedReasons(AppSettings(keepsAwakeDuringTests: false)) == [.manual, .build, .aiSession])
        #expect(KeepAwakePolicy.allowedReasons(AppSettings(keepsAwakeWhileAIWorks: false)) == [.manual, .build, .tests])
        #expect(KeepAwakePolicy.allowedReasons(AppSettings(keepsAwakeDuringBuilds: false, keepsAwakeDuringTests: false, keepsAwakeWhileAIWorks: false)) == [.manual])
    }

    @Test(arguments: AIActivityState.allCases)
    func onlyAWorkingAISessionCounts(_ state: AIActivityState) {
        let active = KeepAwakePolicy.activeReasons(isManualOn: false, isBuilding: false, isTesting: false, aiStates: [state])

        #expect(active == (state == .working ? [.aiSession] : []))
    }

    @Test func activeReasonsCollectEveryRunningWork() {
        let active = KeepAwakePolicy.activeReasons(isManualOn: true, isBuilding: true, isTesting: true, aiStates: [.needsAnswer, .working])

        #expect(active == Self.all)
    }

    @Test func theReleaseWaitsThirtySeconds() {
        #expect(KeepAwakePolicy.releaseDelay == .seconds(30))
    }
}
