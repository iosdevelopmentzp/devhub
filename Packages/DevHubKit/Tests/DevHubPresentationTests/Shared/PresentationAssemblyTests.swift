import DevHubDomain
import Foundation
import DevHubMocks
import DevHubTestSupport
import Testing
@testable import DevHubPresentation

@Suite struct PresentationAssemblyTests {
    @Test func previewBuilds() {
        let assembly = PresentationAssembly.preview()
        #expect(assembly.worktrees.worktrees.isEmpty == false)
    }

    @Test func previewHoldsTheMockState() {
        let assembly = PresentationAssembly.preview()

        #expect(assembly.worktrees.worktrees == MockData.worktrees)
        #expect(assembly.worktrees.derivedDataSizes == MockData.derivedDataSizes)
        #expect(assembly.simulators.groups == MockData.simulatorGroups)
        #expect(assembly.identity.apps == MockData.installedApps)
        #expect(assembly.usage.usage == MockData.usage)
        #expect(assembly.activity.events == MockData.recentEvents)
    }

    @Test func previewStartsOnTheFirstProjectAndHome() {
        let assembly = PresentationAssembly.preview()

        #expect(assembly.session.projects == MockData.projects)
        #expect(assembly.session.selectedProject == MockData.projects[0])
        #expect(assembly.navigator.selection == .feature(.home))
        #expect(assembly.settings.values == AppSettings())
        #expect(assembly.commandLog.entries.map(\.kind) == [.action, .action, .action])
        #expect(assembly.operations.latest(at: .git)?.failureMessage != nil)
        #expect(assembly.operations.running.map(\.title) == ["Regenerate Project"])
        #expect(assembly.output.isVisible == false)
        #expect(assembly.layout.size == WindowLayout.defaultSize)
        #expect(assembly.toaster.text == nil)
    }

    @Test func previewWiresEveryStore() {
        let assembly = PresentationAssembly.preview()
        let stores: [AnyObject] = [
            assembly.commandLog, assembly.events, assembly.session, assembly.config, assembly.configActions, assembly.navigator, assembly.activity,
            assembly.toaster, assembly.hints, assembly.output, assembly.layout, assembly.settings,
            assembly.workspace, assembly.usage, assembly.worktrees, assembly.git, assembly.changes,
            assembly.branchStatus, assembly.simulators, assembly.identity, assembly.build,
            assembly.logs, assembly.messaging, assembly.aiSessions, assembly.appActions
        ]

        #expect(Set(stores.map(ObjectIdentifier.init)).count == 25)
    }

    @Test func theTrackingSettingStartsAndStopsTheAIActivityReader() {
        let assembly = PresentationAssembly.preview()

        assembly.settings.values.tracksAISessions = false
        assembly.settings.values.tracksAISessions = true
        #expect(assembly.aiActivity.isTracking)

        assembly.settings.values.tracksAISessions = false
        #expect(assembly.aiActivity.isTracking == false)
    }

    @Test func theAITabReadsTheActivityOfTheReader() async throws {
        let assembly = PresentationAssembly.preview()

        assembly.settings.values.tracksAISessions = false
        assembly.settings.values.tracksAISessions = true
        try await waitUntil { assembly.aiSessions.activities.isEmpty == false }
        #expect(assembly.aiSessions.activities == assembly.aiActivity.activities)

        assembly.settings.values.tracksAISessions = false
        #expect(assembly.aiSessions.activities.isEmpty)
    }

    @Test func aUsageReadReachesTheAlertStore() {
        let assembly = PresentationAssembly.preview()
        let limit = UsageLimit(id: "five_hour", title: "Session", usedFraction: 0.85, resetsAt: .now.addingTimeInterval(7_200))

        assembly.usage.onRead?(ClaudeUsage(plan: "Max", limits: [limit], updatedAt: .now), nil)

        #expect(assembly.activity.events.first?.title == "Claude session limit: 85% used")
        #expect(assembly.activity.events.first?.kind == .usageLimits)
        #expect(assembly.activity.events.first?.target == .aiSessions)
    }

    @Test func runsOnMainActor() {
        MainActor.assertIsolated()
    }
}
