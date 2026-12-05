import DevHubDomain
@testable import DevHubMocks
import DevHubTestSupport
import Testing
@testable import DevHubPresentation

@Suite struct KeepAwakeStoreTests {
    private let harness = StoreHarness()

    private var store: KeepAwakeStore {
        harness.keepAwake
    }

    private var wait: ManualWait {
        harness.keepAwakeWait
    }

    private var calls: [SpySleepPreventer.Call] {
        harness.spies.sleep.calls
    }

    init() {
        harness.keepAwake.connect(events: harness.events, settings: harness.settings, ai: harness.aiActivity, wait: { [wait = harness.keepAwakeWait] in try await wait.wait($0) })
    }

    @Test func toggleOnPreventsSleep() {
        harness.keepAwake.toggle()

        #expect(harness.keepAwake.isActive)
        #expect(harness.spies.sleep.calls == [.preventSleep(reason: "DevHub: Keep Mac awake", keepsDisplayOn: false)])
        #expect(harness.lastActivity?.title == "Keep Mac awake: on")
    }

    @Test func toggleOffAllowsSleep() {
        harness.keepAwake.toggle()

        harness.keepAwake.toggle()

        #expect(harness.keepAwake.isActive == false)
        #expect(harness.spies.sleep.calls.last == .allowSleep)
        #expect(harness.lastActivity?.title == "Keep Mac awake: off")
    }

    @Test func failureStaysOffAndIsLogged() {
        harness.spies.sleep.preventError = TestError.scripted("denied")

        harness.keepAwake.toggle()

        #expect(harness.keepAwake.isActive == false)
        #expect(harness.lastActivity?.title == "Could not keep the Mac awake")
        #expect(harness.lastActivity?.outcome == .failure)
    }

    @Test func displayIsOffByDefault() {
        #expect(harness.keepAwake.keepsDisplayOn == false)
    }

    @Test func toggleDisplayWhileOffOnlySavesTheChoice() {
        harness.keepAwake.toggleDisplay()

        #expect(harness.keepAwake.keepsDisplayOn)
        #expect(harness.keepAwake.isActive == false)
        #expect(harness.spies.sleep.calls.isEmpty)
        #expect(harness.store.bool(forKey: "keepAwake.keepsDisplayOn"))
    }

    @Test func savedChoiceIsReadOnStart() {
        let store = InMemoryKeyValueStore()
        store.set(true, forKey: "keepAwake.keepsDisplayOn")
        let keepAwake = KeepAwakeStore(preventer: harness.spies.sleep, activity: harness.activity, store: store)

        keepAwake.toggle()

        #expect(keepAwake.keepsDisplayOn)
        #expect(harness.spies.sleep.calls == [.preventSleep(reason: "DevHub: Keep Mac awake with the display on", keepsDisplayOn: true)])
        #expect(harness.lastActivity?.title == "Keep Mac awake: on, display on")
    }

    @Test func toggleDisplayWhileOnReplacesTheAssertion() {
        harness.keepAwake.toggle()

        harness.keepAwake.toggleDisplay()

        #expect(harness.keepAwake.isActive)
        #expect(harness.spies.sleep.calls == [
            .preventSleep(reason: "DevHub: Keep Mac awake", keepsDisplayOn: false),
            .allowSleep,
            .preventSleep(reason: "DevHub: Keep Mac awake with the display on", keepsDisplayOn: true),
        ])
    }

    @Test func failedSwitchWhileOnTurnsOffAndIsLogged() {
        harness.keepAwake.toggle()
        harness.spies.sleep.preventError = TestError.scripted("denied")

        harness.keepAwake.toggleDisplay()

        #expect(harness.keepAwake.isActive == false)
        #expect(harness.spies.sleep.calls.last == .preventSleep(reason: "DevHub: Keep Mac awake with the display on", keepsDisplayOn: true))
        #expect(harness.lastActivity?.outcome == .failure)
    }

    // MARK: Work that keeps the Mac awake

    @Test func aBuildHoldsAndReleasesAfterTheDelay() async throws {
        harness.events.post(.buildStarted(simulatorID: "sim-1"))

        #expect(store.heldReason == .build)
        #expect(store.isActive == false)
        #expect(calls == [.preventSleep(reason: "DevHub: Keep Mac awake during a build", keepsDisplayOn: false)])

        harness.events.post(.buildFinished(simulatorID: "sim-1", launch: nil))
        try await waitUntil { wait.pendingCount == 1 }

        #expect(store.heldReason == .build)
        #expect(wait.durations == [.seconds(30)])
        #expect(calls.count == 1)

        wait.resumeAll()
        try await waitUntil { store.heldReason == nil }

        #expect(calls.last == .allowSleep)
    }

    @Test func twoBuildsInARowKeepOneAssertion() async throws {
        harness.events.post(.buildStarted(simulatorID: "sim-1"))
        harness.events.post(.buildFinished(simulatorID: "sim-1", launch: nil))
        try await waitUntil { wait.pendingCount == 1 }

        harness.events.post(.buildStarted(simulatorID: "sim-1"))
        try await waitUntil { wait.pendingCount == 0 }

        #expect(store.heldReason == .build)
        #expect(calls == [.preventSleep(reason: "DevHub: Keep Mac awake during a build", keepsDisplayOn: false)])
    }

    @Test func theSwitchByHandStaysThroughABuild() async throws {
        store.toggle()
        harness.events.post(.buildStarted(simulatorID: "sim-1"))
        harness.events.post(.buildFinished(simulatorID: "sim-1", launch: nil))

        #expect(store.heldReason == .manual)
        #expect(store.isActive)
        #expect(wait.durations.isEmpty)
        #expect(calls == [.preventSleep(reason: "DevHub: Keep Mac awake", keepsDisplayOn: false)])
    }

    @Test func turningTheSwitchOffDuringABuildKeepsTheBuildHold() {
        store.toggle()
        harness.events.post(.buildStarted(simulatorID: "sim-1"))

        store.toggle()

        #expect(store.heldReason == .build)
        #expect(calls == [
            .preventSleep(reason: "DevHub: Keep Mac awake", keepsDisplayOn: false),
            .allowSleep,
            .preventSleep(reason: "DevHub: Keep Mac awake during a build", keepsDisplayOn: false),
        ])
        #expect(harness.lastActivity?.title == "Keep Mac awake: off")
        #expect(harness.lastActivity?.detail == "The Mac stays awake while a build runs")
    }

    @Test func theSwitchByHandAfterABuildReleasesAtOnce() async throws {
        harness.events.post(.buildStarted(simulatorID: "sim-1"))
        store.toggle()
        harness.events.post(.buildFinished(simulatorID: "sim-1", launch: nil))

        store.toggle()

        #expect(store.heldReason == nil)
        #expect(calls.last == .allowSleep)
        #expect(wait.durations.isEmpty)
    }

    @Test func aReasonThatIsOffInSettingsDoesNothing() {
        harness.settings.values.keepsAwakeDuringBuilds = false

        harness.events.post(.buildStarted(simulatorID: "sim-1"))

        #expect(store.heldReason == nil)
        #expect(calls.isEmpty)
    }

    @Test func aTestRunHoldsUntilItEnds() async throws {
        harness.events.post(.testRunChanged(worktreeID: "/repo", isRunning: true))

        #expect(store.heldReason == .tests)
        #expect(calls == [.preventSleep(reason: "DevHub: Keep Mac awake during a test run", keepsDisplayOn: false)])

        harness.events.post(.testRunChanged(worktreeID: "/repo", isRunning: false))
        try await waitUntil { wait.pendingCount == 1 }
        wait.resumeAll()

        try await waitUntil { store.heldReason == nil }
    }

    @Test func anAISessionThatWaitsDoesNotHold() async throws {
        harness.aiActivity.start()
        harness.spies.aiActivity.emit([AIActivitySample.waiting])
        try await waitUntil { harness.aiActivity.waitingCount == 1 }

        #expect(store.heldReason == nil)
        #expect(calls.isEmpty)

        harness.spies.aiActivity.emit([AIActivitySample.working])

        try await waitUntil { store.heldReason == .aiSession }
        #expect(calls == [.preventSleep(reason: "DevHub: Keep Mac awake while an AI session works", keepsDisplayOn: false)])
    }

    @Test func theWorkUsesTheChosenDisplayMode() {
        store.toggleDisplay()

        harness.events.post(.buildStarted(simulatorID: "sim-1"))

        #expect(calls == [.preventSleep(reason: "DevHub: Keep Mac awake during a build with the display on", keepsDisplayOn: true)])
    }

    @Test func aFailedHoldForWorkIsLogged() {
        harness.spies.sleep.preventError = TestError.scripted("denied")

        harness.events.post(.buildStarted(simulatorID: "sim-1"))

        #expect(store.heldReason == nil)
        #expect(harness.lastActivity?.title == "Could not keep the Mac awake")
        #expect(harness.lastActivity?.outcome == .failure)
    }
}
