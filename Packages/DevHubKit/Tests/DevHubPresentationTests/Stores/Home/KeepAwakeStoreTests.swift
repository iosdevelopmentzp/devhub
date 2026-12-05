import DevHubDomain
@testable import DevHubMocks
import DevHubTestSupport
import Testing
@testable import DevHubPresentation

@Suite struct KeepAwakeStoreTests {
    private let harness = StoreHarness()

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
}
