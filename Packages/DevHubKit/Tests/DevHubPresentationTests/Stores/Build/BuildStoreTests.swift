import Foundation
import Testing
import DevHubDomain
import DevHubTestSupport
@testable import DevHubMocks
@testable import DevHubPresentation

@Suite struct BuildStoreTests {
    private let harness = StoreHarness()
    private let simulator = SimulatorSample.shutdown
    private let product = BuildProduct(appPath: "/tmp/DevHubTests/App.app", bundleID: "com.example.app")

    init() {
        harness.simulators.groups = SimulatorSample.shutdownOnly
        harness.spies.build.locateProductResult = .success(product)
    }

    private var store: BuildStore {
        harness.build
    }

    private var savedRunOptions: [String: SimulatorRunOptions]? {
        harness.store.decode([String: SimulatorRunOptions].self, forKey: "simulators.runOptions")
    }

    private var hasFinished: Bool {
        harness.postedLabels.contains { $0.hasPrefix("buildFinished") }
    }

    private func request(path: String, attachDebugger: Bool, launchesApp: Bool = true) -> BuildRequest {
        BuildRequest(
            projectPath: path,
            container: nil,
            scheme: "App",
            configuration: "Debug",
            incremental: true,
            simulatorUDID: simulator.id,
            simulatorName: simulator.name,
            cleanInstall: false,
            launch: .none,
            attachDebugger: attachDebugger,
            launchesApp: launchesApp
        )
    }

    // MARK: Persistence

    @Test func defaultsComeFromTheProject() {
        #expect(store.state.scheme == "App")
        #expect(store.state.configuration == "Debug")
        #expect(store.state.targetSimulatorID == nil)
        #expect(store.source == .context)
        #expect(store.oneRunSource == nil)
        #expect(store.target == simulator)
    }

    @Test func targetAndRunOptionsAreRestored() {
        let saved = InMemoryKeyValueStore()
        let options = SimulatorRunOptions(scheme: "Saved", configuration: "Release", incremental: false, cleanInstall: true, profileID: nil)
        saved.set(simulator.id, forKey: "simulators.target")
        saved.encode([simulator.id: options], forKey: "simulators.runOptions")

        let store = StoreHarness(store: saved).build

        #expect(store.state.targetSimulatorID == simulator.id)
        #expect(store.state.scheme == "Saved")
        #expect(store.state.configuration == "Release")
        #expect(store.state.incremental == false)
        #expect(store.state.cleanInstall)
        #expect(store.source == .context)
    }

    @Test func anOldSourceSavedForASimulatorIsIgnored() throws {
        let saved = InMemoryKeyValueStore()
        saved.set(simulator.id, forKey: "simulators.target")
        saved.set(Data(#"{"\#(simulator.id)":{"scheme":"Saved","configuration":"Release","incremental":true,"cleanInstall":false,"source":{"worktree":{"_0":"/tmp/DevHubTests/App-feature"}}}}"#.utf8), forKey: "simulators.runOptions")

        let harness = StoreHarness(store: saved)
        harness.simulators.groups = SimulatorSample.shutdownOnly

        #expect(harness.build.state.scheme == "Saved")
        #expect(harness.build.state.configuration == "Release")
        #expect(harness.build.source == .context)
        #expect(saved.data(forKey: "build.source.\(ProjectSample.app.id)") == nil)
    }

    @Test func optionsAreWrittenForTheSelectedTarget() {
        store.selectTarget(id: simulator.id)
        store.setScheme("Other")
        store.setConfiguration("Release")
        store.setIncremental(false)
        store.setCleanInstall(true)

        #expect(harness.store.string(forKey: "simulators.target") == simulator.id)
        #expect(savedRunOptions == [simulator.id: SimulatorRunOptions(scheme: "Other", configuration: "Release", incremental: false, cleanInstall: true, profileID: nil)])
        #expect(store.willCleanInstall(on: simulator.id))
    }

    @Test func optionsAreNotWrittenWithoutATarget() {
        store.setScheme("Other")

        #expect(store.state.scheme == "Other")
        #expect(harness.store.data(forKey: "simulators.runOptions") == nil)
    }

    @Test func selectTargetLoadsThatTargetsOptions() {
        let saved = InMemoryKeyValueStore()
        let options = SimulatorRunOptions(scheme: "App", configuration: "Release", incremental: true, cleanInstall: false, profileID: nil)
        saved.encode([SimulatorSample.booted.id: options], forKey: "simulators.runOptions")
        let harness = StoreHarness(store: saved)
        harness.simulators.groups = SimulatorSample.groups

        harness.build.selectTarget(id: SimulatorSample.booted.id)

        #expect(harness.build.state.configuration == "Release")
        #expect(harness.build.target == SimulatorSample.booted)
        #expect(harness.build.isTarget(SimulatorSample.booted.id))
    }

    @Test func targetFallsBackToABootedSimulator() {
        harness.simulators.groups = SimulatorSample.groups

        #expect(store.target == SimulatorSample.booted)

        store.selectTarget(id: SimulatorSample.pad.id)

        #expect(store.target == SimulatorSample.pad)
    }

    // MARK: Source

    @Test func theDefaultSourceFollowsTheContext() {
        harness.worktrees.worktrees = [WorktreeSample.main, WorktreeSample.feature]

        #expect(store.sourcePath == WorktreeSample.main.path)
        #expect(store.sourceWorktreeID == nil)

        harness.workContext.makeActive(WorktreeSample.feature.path)

        #expect(store.source == .context)
        #expect(store.sourcePath == WorktreeSample.feature.path)
        #expect(store.sourceWorktreeID == WorktreeSample.feature.id)
        #expect(store.pinnedWorktreeID == nil)
        #expect(store.sourceLabel == "feature/login")
    }

    @Test func aRunBuildsTheActiveCheckout() async throws {
        harness.worktrees.worktrees = [WorktreeSample.main, WorktreeSample.feature]
        harness.workContext.makeActive(WorktreeSample.feature.path)

        store.run()

        try await waitUntil { hasFinished }
        #expect(harness.spies.build.calls.first == .build(request(path: WorktreeSample.feature.path, attachDebugger: false)))
    }

    @Test func pinPicksALinkedWorktree() {
        harness.worktrees.worktrees = [WorktreeSample.main, WorktreeSample.feature]

        store.pin(worktreeID: WorktreeSample.feature.id)

        #expect(store.source == .worktree(WorktreeSample.feature.path))
        #expect(store.sourceWorktreeID == WorktreeSample.feature.id)
        #expect(store.pinnedWorktreeID == WorktreeSample.feature.id)
        #expect(store.sourcePath == WorktreeSample.feature.path)
        #expect(store.sourceLabel == "feature/login")
    }

    @Test func aPinStaysWhenTheContextChanges() {
        harness.worktrees.worktrees = [WorktreeSample.main, WorktreeSample.feature]
        store.pin(worktreeID: WorktreeSample.main.id)

        harness.workContext.makeActive(WorktreeSample.feature.path)

        #expect(store.source == .main)
        #expect(store.sourcePath == WorktreeSample.main.path)
    }

    @Test func pinningTheMainWorktreePinsTheMainCheckout() {
        harness.worktrees.worktrees = [WorktreeSample.main, WorktreeSample.feature]

        store.pin(worktreeID: WorktreeSample.main.id)

        #expect(store.source == .main)
        #expect(store.sourcePath == WorktreeSample.main.path)
        #expect(store.sourceLabel == "dev · main checkout")
    }

    @Test func pinBranchPrefersAnExistingWorktree() {
        harness.worktrees.worktrees = [WorktreeSample.main, WorktreeSample.feature]

        store.pin(branch: "origin/feature/login")

        #expect(store.source == .worktree(WorktreeSample.feature.path))
    }

    @Test func pinBranchWithoutAWorktreeWaitsForTheRun() {
        store.pin(branch: "origin/feature/new")

        #expect(store.source == .branch("feature/new"))
        #expect(store.sourcePath == ProjectSample.path)
        #expect(store.sourceLabel == "feature/new · new worktree on run")
    }

    @Test func useContextRemovesThePinAndItsSavedValue() {
        harness.worktrees.worktrees = [WorktreeSample.main, WorktreeSample.feature]
        store.pin(worktreeID: WorktreeSample.feature.id)
        #expect(harness.store.data(forKey: "build.source.\(ProjectSample.app.id)") != nil)

        store.useContext()

        #expect(store.source == .context)
        #expect(harness.store.data(forKey: "build.source.\(ProjectSample.app.id)") == nil)
    }

    @Test func thePinIsSavedPerProjectAndRestoredByANewStore() {
        harness.worktrees.worktrees = [WorktreeSample.main, WorktreeSample.feature]
        store.pin(worktreeID: WorktreeSample.feature.id)

        let restored = StoreHarness(store: harness.store).build

        #expect(restored.source == .worktree(WorktreeSample.feature.path))
    }

    @Test func eachProjectHasItsOwnPin() {
        let harness = StoreHarness(projects: [ProjectSample.app, ProjectSample.other])
        harness.build.pin(branch: "feature/new")

        harness.session.selectedProjectID = ProjectSample.other.id

        #expect(harness.build.source == .context)

        harness.session.selectedProjectID = ProjectSample.app.id

        #expect(harness.build.source == .branch("feature/new"))
    }

    @Test func thePinSurvivesAChangeOfTheTarget() {
        harness.simulators.groups = SimulatorSample.groups
        store.selectTarget(id: simulator.id)
        store.pin(branch: "feature/new")

        store.selectTarget(id: SimulatorSample.booted.id)

        #expect(store.source == .branch("feature/new"))
        #expect(StoreHarness(store: harness.store).build.source == .branch("feature/new"))
    }

    // MARK: Events

    @Test func projectChangedLoadsThePinOfTheProjectAndRefreshesSchemes() async throws {
        let harness = StoreHarness(projects: [ProjectSample.app, ProjectSample.other])
        let store = harness.build
        harness.spies.build.schemesResult = ["App", "AppTests"]
        store.pin(branch: "feature/new")

        harness.session.selectedProjectID = ProjectSample.other.id

        #expect(store.source == .context)
        try await waitUntil { store.schemes == ["App", "AppTests"] }
        #expect(harness.spies.build.calls.contains(.schemes(projectPath: ProjectSample.other.path)))
        #expect(store.schemeOptions == ["App", "AppTests"])
    }

    @Test func refreshSchemesReplacesAMissingScheme() async {
        harness.spies.build.schemesResult = ["App", "AppTests"]
        store.setScheme("Gone")

        await store.refreshSchemes()

        #expect(store.state.scheme == "App")
    }

    @Test func schemeOptionsFallBackToTheCurrentScheme() {
        #expect(store.schemeOptions == ["App"])
    }

    @Test func aRemovedPinnedWorktreeGivesTheContext() {
        harness.worktrees.worktrees = [WorktreeSample.main, WorktreeSample.feature]
        store.pin(worktreeID: WorktreeSample.feature.id)
        harness.worktrees.worktrees = [WorktreeSample.main]

        harness.events.post(.worktreesChanged)

        #expect(store.source == .context)
        #expect(harness.store.data(forKey: "build.source.\(ProjectSample.app.id)") == nil)
        #expect(harness.lastActivity?.title == "Build source follows the context again")
        #expect(harness.lastActivity?.outcome == .info)
    }

    // MARK: Run

    @Test func runBuildsInstallsAndLaunches() async throws {
        harness.spies.build.buildEvents = [.step("Compiling", progress: 0.5), .output("line 1")]

        store.run()

        #expect(store.state.phase == .running(step: "Preparing", progress: nil))
        #expect(store.isRunning)
        #expect(harness.postedLabels.first == "buildStarted(sim-off)")
        #expect(harness.store.string(forKey: "simulators.target") == simulator.id)
        try await waitUntil { hasFinished }
        guard case .succeeded = store.state.phase else {
            Issue.record("Expected a succeeded phase, got \(store.state.phase)")
            return
        }
        #expect(store.log == ["line 1", "App: \(product.appPath)"])
        #expect(harness.postedLabels.contains("buildFinished(sim-off, - -)"))
        #expect(harness.spies.build.calls == [
            .build(request(path: ProjectSample.path, attachDebugger: false)),
            .locateProduct(request(path: ProjectSample.path, attachDebugger: false), hints: []),
        ])
        #expect(harness.spies.simulators.calls.prefix(5) == [
            .boot(udid: simulator.id),
            .waitUntilBooted(udid: simulator.id),
            .install(udid: simulator.id, appPath: product.appPath),
            .openInSimulatorApp(udid: simulator.id),
            .launch(udid: simulator.id, bundleID: product.bundleID, waitForDebugger: false, environment: [:]),
        ])
        #expect(harness.lastActivity?.title == "Launched App")
        #expect(harness.lastActivity?.outcome == .success)
    }

    @Test func hasLogIsSetByTheFirstOutputLineAndResetByTheNextRun() async throws {
        harness.spies.build.buildEvents = [.output("line 1")]
        #expect(store.hasLog == false)

        store.run()

        #expect(store.hasLog == false)
        try await waitUntil { hasFinished }
        #expect(store.hasLog)
    }

    @Test func aSecondRunWhileRunningIsIgnored() async throws {
        store.run()
        store.run()

        try await waitUntil { hasFinished }
        #expect(harness.postCount("buildStarted(sim-off)") == 1)
        #expect(harness.spies.build.calls.filter { if case .build = $0 { true } else { false } }.count == 1)
    }

    @Test func runWithoutASimulatorDoesNothing() {
        harness.simulators.groups = []

        store.run()

        #expect(store.isRunning == false)
        #expect(harness.postedLabels.isEmpty)
    }

    @Test func aBuildErrorFailsTheRun() async throws {
        harness.spies.build.buildError = BuildError.failed("Compile error")

        store.run()

        try await waitUntil { hasFinished }
        #expect(store.state.phase == .failed("Compile error"))
        #expect(harness.lastActivity?.title == "Build failed")
        #expect(harness.lastActivity?.detail == "Compile error")
        #expect(harness.lastActivity?.outcome == .failure)
    }

    @Test func aFailedBuildWhileThePanelIsClosedNotifiesAndMarksTheIcon() async throws {
        harness.spies.build.buildError = BuildError.failed("Compile error")

        store.run()

        try await waitUntil { hasFinished }
        #expect(harness.notifier.hasUnseenFailure)
        try await waitUntil { harness.spies.notifications.posted == [.post(title: "❌ Build failed: App", body: "Compile error", target: .build)] }
    }

    @Test func cancelReturnsToIdle() async throws {
        store.run()
        store.cancel()

        try await waitUntil { hasFinished }
        #expect(store.state.phase == .idle)
        #expect(harness.lastActivity?.title == "Build cancelled")
        #expect(harness.lastActivity?.outcome == .info)
        #expect(harness.postedLabels.contains("buildFinished(sim-off, none)"))
        #expect(harness.spies.build.calls.isEmpty)
    }

    @Test func buildAndAttachAttachesXcode() async throws {
        harness.spies.simulators.launchResult = .success(42)

        store.buildAndAttach()

        try await waitUntil { hasFinished }
        #expect(harness.spies.build.calls.first == .build(request(path: ProjectSample.path, attachDebugger: true)))
        #expect(harness.spies.attacher.calls == [.attach(pid: 42, destination: .simulator(simulator.id), projectPath: ProjectSample.path, container: nil)])
        #expect(harness.lastActivity?.title == "Launched App, Xcode attached")
    }

    @Test func buildAndAttachAsksForAccessibilityFirst() {
        harness.spies.attacher.isTrusted = false

        store.buildAndAttach()

        #expect(store.isRunning == false)
        #expect(harness.spies.attacher.calls == [.requestTrust])
        #expect(harness.lastActivity?.title == "Allow DevHub in Accessibility")
    }

    @Test func buildOnlyBuildsWithoutAnInstallOrALaunch() async throws {
        store.buildOnly()

        #expect(store.isRunning)
        try await waitUntil { hasFinished }
        guard case .succeeded(_, let launched) = store.state.phase else {
            Issue.record("Expected a succeeded phase, got \(store.state.phase)")
            return
        }
        #expect(launched == false)
        #expect(store.log == ["App: \(product.appPath)"])
        #expect(harness.spies.build.calls == [
            .build(request(path: ProjectSample.path, attachDebugger: false, launchesApp: false)),
            .locateProduct(request(path: ProjectSample.path, attachDebugger: false, launchesApp: false), hints: []),
        ])
        #expect(harness.spies.simulators.calls.first == .boot(udid: simulator.id))
        #expect(harness.spies.simulators.calls.contains(.install(udid: simulator.id, appPath: product.appPath)) == false)
        #expect(harness.spies.simulators.calls.contains { if case .launch = $0 { true } else { false } } == false)
        #expect(harness.postedLabels.contains("buildFinished(sim-off, none)"))
        #expect(harness.lastActivity?.title == "Built App")
        #expect(harness.lastActivity?.outcome == .success)
        try await waitUntil { harness.spies.notifications.posted.count == 1 }
        #expect(harness.spies.notifications.posted.first == .post(title: "✅ Built App", body: "Debug · \(ProjectSample.path.abbreviatingHome)", target: .build))
    }

    @Test func runBranchCreatesAWorktreeFirst() async throws {
        harness.spies.worktrees.createResult = .success(NewWorktree(path: WorktreeSample.created.path, branch: "feature/created"))
        harness.spies.worktrees.nextListResults = [.success([WorktreeSample.main])]
        harness.spies.worktrees.listResult = .success([WorktreeSample.main, WorktreeSample.created])

        store.run(branch: "origin/feature/created")

        try await waitUntil { hasFinished }
        #expect(harness.spies.worktrees.calls.prefix(3) == [
            .list(projectPath: ProjectSample.path),
            .create(branch: "feature/created", base: "origin/main", projectPath: ProjectSample.path),
            .list(projectPath: ProjectSample.path),
        ])
        #expect(harness.postedLabels.contains("worktreeCheckoutPrepared"))
        #expect(harness.activityTitles.contains("Created worktree"))
        #expect(harness.spies.build.calls.first == .build(request(path: WorktreeSample.created.path, attachDebugger: false)))
    }

    @Test func runBranchBuildsInTheWorktreeThatSwitchedToItSinceTheLastList() async throws {
        harness.spies.worktrees.listResult = .success([WorktreeSample.main, WorktreeSample.created])

        store.run(branch: "origin/feature/created")

        try await waitUntil { hasFinished }
        #expect(harness.spies.worktrees.calls.contains { if case .create = $0 { true } else { false } } == false)
        #expect(harness.postedLabels.contains("worktreeCheckoutPrepared"))
        #expect(harness.activityTitles.contains("Created worktree") == false)
        #expect(harness.spies.build.calls.first == .build(request(path: WorktreeSample.created.path, attachDebugger: false)))
    }

    @Test func aFailedWorktreeCreationFailsTheRun() async throws {
        harness.spies.worktrees.createResult = .failure(TestError.scripted("exists"))

        store.run(branch: "feature/created")

        try await waitUntil { hasFinished }
        #expect(Array(harness.activityTitles.prefix(2)) == ["Build failed", "Could not create worktree"])
        guard case .failed = store.state.phase else {
            Issue.record("Expected a failed phase, got \(store.state.phase)")
            return
        }
    }

    @Test func aRowRunBuildsThatCheckoutOnceAndKeepsTheSource() async throws {
        harness.worktrees.worktrees = [WorktreeSample.main, WorktreeSample.feature]

        store.run(worktreeID: WorktreeSample.feature.id)

        #expect(store.oneRunSource == .worktree(WorktreeSample.feature.path))
        try await waitUntil { hasFinished }
        #expect(store.source == .context)
        #expect(store.sourcePath == WorktreeSample.main.path)
        #expect(store.oneRunSource == .worktree(WorktreeSample.feature.path))
        #expect(store.oneRunResolution?.path == WorktreeSample.feature.path)
        #expect(harness.store.data(forKey: "build.source.\(ProjectSample.app.id)") == nil)
        #expect(harness.spies.build.calls.first == .build(request(path: WorktreeSample.feature.path, attachDebugger: false)))
        let note = BuildSourceMenuMapper.oneRunNote(store.oneRunSource, resolution: store.oneRunResolution, buildSource: store.sourceResolution, source: store.source, isRunning: store.isRunning, worktrees: harness.worktrees.worktrees)
        #expect(note?.text == "Built from Worktree · feature/login (not the context)")
    }

    @Test func aRowRunOfABranchKeepsThePin() async throws {
        harness.worktrees.worktrees = [WorktreeSample.main, WorktreeSample.feature]
        store.pin(worktreeID: WorktreeSample.feature.id)
        harness.spies.worktrees.listResult = .success([WorktreeSample.main, WorktreeSample.feature, WorktreeSample.created])

        store.run(branch: "feature/created")

        try await waitUntil { hasFinished }
        #expect(store.source == .worktree(WorktreeSample.feature.path))
        #expect(store.oneRunSource == .branch("feature/created"))
        #expect(harness.spies.build.calls.first == .build(request(path: WorktreeSample.created.path, attachDebugger: false)))
    }

    @Test func aRunFromTheRunBarClearsTheRowRun() async throws {
        harness.spies.simulators.listResult = .success(SimulatorSample.shutdownOnly)
        harness.worktrees.worktrees = [WorktreeSample.main, WorktreeSample.feature]
        store.run(worktreeID: WorktreeSample.feature.id)
        try await waitUntil { hasFinished }
        harness.clearPosted()

        store.run()

        #expect(store.oneRunSource == nil)
        try await waitUntil { hasFinished }
        #expect(harness.spies.build.calls.last { if case .build = $0 { true } else { false } } == .build(request(path: WorktreeSample.main.path, attachDebugger: false)))
    }

    @Test func runWithAnIdentityReportsTheLaunch() async throws {
        harness.spies.config.loadResult = LaunchConfigSample.resolved()
        await harness.config.reload()
        harness.simulators.groups = SimulatorSample.shutdownOnly
        harness.spies.build.locateProductResult = .success(product)
        harness.identity.setDesiredDeviceID("device-1", for: simulator.id)

        store.run()

        try await waitUntil { harness.postedLabels.contains("buildFinished(sim-off, staging device-1)") }
        #expect(harness.spies.simulators.calls.contains(.launch(udid: simulator.id, bundleID: product.bundleID, waitForDebugger: false, environment: ["API_ENV": "staging", "APP_DEVICE_ID": "device-1"])))
        #expect(harness.identity.savedDeviceIDs == ["device-1"])
        #expect(harness.identity.settings(for: simulator.id).appliedIdentity == "device-1")
        #expect(harness.identity.settings(for: simulator.id).lastLaunch?.profileID == "staging")
    }

    @Test func lastBuiltAppPathAsksForTheSource() {
        harness.spies.build.lastBuiltAppPathResult = product.appPath

        #expect(store.lastBuiltAppPath() == product.appPath)
        #expect(harness.spies.build.calls == [.lastBuiltAppPath(projectPath: ProjectSample.path, scheme: "App", configuration: "Debug")])
        #expect(harness.spies.build.lastBuiltAppPathPlatforms == [false])
    }

    @Test func theProjectConfigChoosesTheSchemesTheConfigurationAndTheContainer() async throws {
        harness.spies.build.schemesResult = ["App", "AppTests", "Tools"]
        let xcode = XcodeConfig(container: "App.xcworkspace", scheme: "Tools", configuration: "Release", schemes: ["Tools", "App"])
        harness.spies.config.loadResult = ResolvedConfig(project: ProjectConfig(xcode: xcode), actions: [], tabs: [], issues: [], layers: [])
        await harness.config.reload()

        await store.refreshSchemes()

        #expect(store.schemeOptions == ["Tools", "App"])
        #expect(store.state.scheme == "Tools")
        #expect(store.state.configuration == "Release")
        store.run()
        try await waitUntil { hasFinished }
        let build = harness.spies.build.calls.first { if case .build = $0 { true } else { false } }
        guard case .build(let request) = build else {
            Issue.record("Expected a build call")
            return
        }
        #expect(request.container == "App.xcworkspace")
        #expect(request.scheme == "Tools")
        #expect(request.configuration == "Release")
    }

    @Test func theChosenLaunchProfileRunsAndIsSavedPerSimulator() async throws {
        let staging = LaunchProfile(id: "staging", title: "Staging", env: ["API_ENV": "staging"], args: ["-Debug"])
        let production = LaunchProfile(id: "production", title: "Production", cleanInstall: true)
        harness.spies.config.loadResult = ResolvedConfig(project: ProjectConfig(launch: LaunchConfig(profiles: [staging, production])), actions: [], tabs: [], issues: [], layers: [])
        await harness.config.reload()
        #expect(store.profile == staging)

        store.selectTarget(id: simulator.id)
        store.setProfile("production")
        store.run()
        try await waitUntil { hasFinished }

        #expect(savedRunOptions?[simulator.id]?.profileID == "production")
        let build = harness.spies.build.calls.first { if case .build = $0 { true } else { false } }
        guard case .build(let request) = build else {
            Issue.record("Expected a build call")
            return
        }
        #expect(request.cleanInstall)
        #expect(request.launch == LaunchPlan(profile: production, identityConfig: nil, identity: nil, baseURLVariable: nil))
    }

    @Test func aCommandProjectRunsItsCommandsInsteadOfXcodebuild() async throws {
        harness.spies.config.loadResult = ResolvedConfig(project: ProjectConfig(kind: .command, build: CommandConfig(command: "scripts/build.sh"), run: CommandConfig(command: "scripts/run.sh")), actions: [], tabs: [], issues: [], layers: [])
        await harness.config.reload()
        #expect(store.commandsSummary == "scripts/build.sh → scripts/run.sh")

        store.buildAndAttach()
        #expect(store.isRunning == false)
        #expect(harness.lastActivity?.title == "Build & Attach needs an Xcode project")
        store.runLastBuild()
        #expect(store.isRunning == false)
        #expect(harness.lastActivity?.title == "Run Last Build needs an Xcode project")

        store.run()
        try await waitUntil { hasFinished }

        #expect(harness.spies.scripts.calls.map(\.executable) == [ProjectSample.path + "/scripts/build.sh", ProjectSample.path + "/scripts/run.sh"])
        #expect(harness.spies.scripts.calls.first?.environment["DEVHUB_SIMULATOR_UDID"] == simulator.id)
        #expect(harness.spies.build.calls.contains { if case .build = $0 { true } else { false } } == false)
    }

    @Test func issuesAreCollectedOnceAndResetByTheNextRun() async throws {
        let issue = BuildIssue(severity: .error, path: "/a.swift", line: 1, column: 2, message: "boom")
        harness.spies.build.buildEvents = [.issue(issue), .issue(issue)]

        store.run()
        try await waitUntil { hasFinished }

        #expect(store.issues == [issue])
    }

    @Test func writeFixPromptSavesTheErrorsOfTheLastBuild() async throws {
        let issue = BuildIssue(severity: .error, path: "/a.swift", line: 1, column: 2, message: "boom")
        harness.spies.build.buildEvents = [.issue(issue)]
        harness.spies.reviewPrompts.saveResult = .success("/tmp/prompts/fix-build-app.md")
        store.run()
        try await waitUntil { hasFinished }

        let path = await store.writeFixPrompt()

        #expect(path == "/tmp/prompts/fix-build-app.md")
        let prompt = try #require(harness.spies.reviewPrompts.savedPrompts.first)
        #expect(prompt.hasPrefix("# Build errors of App in"))
        #expect(prompt.contains("- `/a.swift:1`: boom"))
        #expect(harness.spies.reviewPrompts.calls.first == .saveNamed(prompt, name: "fix-build-app"))
    }

    @Test func writeFixPromptWithoutErrorsSaysNothingToFix() async {
        let path = await store.writeFixPrompt()

        #expect(path == nil)
        #expect(harness.lastActivity?.title == "Nothing to fix")
        #expect(harness.spies.reviewPrompts.calls.isEmpty)
    }

    // MARK: Manual schemes

    @Test func addedSchemeJoinsTheOptionsAndIsSelected() {
        store.addScheme(" Tools ")

        #expect(store.manualSchemes == ["Tools"])
        #expect(store.schemeOptions == ["App", "Tools"])
        #expect(store.state.scheme == "Tools")
        #expect(harness.store.decode([String].self, forKey: "build.manualSchemes.\(ProjectSample.app.id)") == ["Tools"])
    }

    @Test func addingAVisibleSchemeChangesNothing() async {
        harness.spies.build.schemesResult = ["App", "AppTests"]
        await store.refreshSchemes()

        store.addScheme("AppTests")

        #expect(store.manualSchemes.isEmpty)
        #expect(store.state.scheme == "App")
    }

    @Test func removingTheSelectedSchemeFallsBackToTheProjectScheme() {
        store.addScheme("Tools")

        store.removeScheme("Tools")

        #expect(store.manualSchemes.isEmpty)
        #expect(store.state.scheme == "App")
        #expect(harness.store.decode([String].self, forKey: "build.manualSchemes.\(ProjectSample.app.id)") == nil)
    }

    @Test func refreshKeepsASelectedManualScheme() async {
        harness.spies.build.schemesResult = ["App", "AppTests"]
        store.addScheme("Tools")

        await store.refreshSchemes()

        #expect(store.state.scheme == "Tools")
    }

    @Test func manualSchemesBelongToTheProject() {
        store.addScheme("Tools")

        harness.session.selectedProjectID = ProjectSample.other.id

        #expect(store.manualSchemes.isEmpty)

        harness.session.selectedProjectID = ProjectSample.app.id

        #expect(store.manualSchemes == ["Tools"])
    }

    @Test func suggestionsComeFromTheProjectList() async {
        harness.spies.build.listedSchemesResult = .success(["App", "Tools", "Widget"])
        store.addScheme("Tools")

        await store.loadSchemeSuggestions()

        #expect(harness.spies.build.calls.contains(.listedSchemes(projectPath: ProjectSample.path)))
        #expect(store.newSchemeSuggestions == ["Widget"])
        #expect(store.isLoadingSchemeSuggestions == false)
    }

    @Test func failedSuggestionsAreLogged() async {
        harness.spies.build.listedSchemesResult = .failure(TestError.scripted("xcodebuild failed"))

        await store.loadSchemeSuggestions()

        #expect(store.schemeSuggestions == [])
        #expect(harness.lastActivity?.outcome == .failure)
    }

    @Test func runOnADeviceMarksTheRequestAsPhysical() async throws {
        harness.simulators.groups = [SimulatorGroup(runtime: SimulatorGroup.devicesTitle, simulators: [SimulatorSample.device])]

        store.run(on: SimulatorSample.device.id)

        try await waitUntil { hasFinished }
        var expected = request(path: ProjectSample.path, attachDebugger: false)
        expected.simulatorUDID = SimulatorSample.device.id
        expected.simulatorName = SimulatorSample.device.name
        expected.isPhysicalDevice = true
        #expect(harness.spies.build.calls.first == .build(expected))
        #expect(harness.spies.devices.calls.contains { if case .install = $0 { true } else { false } })
        #expect(harness.spies.simulators.calls.contains { if case .boot = $0 { true } else { false } } == false)
    }

    @Test func buildAndAttachOnADeviceLogsAndDoesNotBuild() {
        harness.simulators.groups = [SimulatorGroup(runtime: SimulatorGroup.devicesTitle, simulators: [SimulatorSample.device])]
        store.selectTarget(id: SimulatorSample.device.id)

        store.buildAndAttach()

        #expect(store.isRunning == false)
        #expect(harness.lastActivity?.title == "Build & Attach is not available on a physical device yet")
        #expect(harness.spies.build.calls.isEmpty)
    }

    // MARK: Last build

    @Test func runLastBuildInstallsTheLastBuildWithoutBuilding() async throws {
        harness.spies.build.lastBuildResult = LastBuild(product: product, builtAt: .now)

        store.runLastBuild()

        try await waitUntil { hasFinished }
        #expect(harness.spies.build.calls == [.lastBuild(projectPath: ProjectSample.path, scheme: "App", configuration: "Debug", isPhysicalDevice: false)])
        #expect(harness.spies.simulators.calls.contains(.install(udid: simulator.id, appPath: product.appPath)))
        #expect(harness.spies.attacher.calls.isEmpty)
        guard case .succeeded(_, let launched) = store.state.phase else {
            Issue.record("Expected a success, got \(store.state.phase)")
            return
        }
        #expect(launched)
        #expect(harness.lastActivity?.title == "Launched the last build of App")
        #expect(harness.lastActivity?.outcome == .success)
    }

    @Test func attachLastBuildAttachesXcode() async throws {
        harness.spies.build.lastBuildResult = LastBuild(product: product, builtAt: .now)
        harness.spies.simulators.launchResult = .success(42)

        store.attachLastBuild()

        try await waitUntil { hasFinished }
        #expect(harness.spies.build.calls.contains { if case .build = $0 { true } else { false } } == false)
        #expect(harness.spies.attacher.calls == [.attach(pid: 42, destination: .simulator(simulator.id), projectPath: ProjectSample.path, container: nil)])
        #expect(harness.lastActivity?.title == "Launched the last build of App, Xcode attached")
    }

    @Test func runLastBuildWithoutABuildFailsAsALaunch() async throws {
        store.runLastBuild()

        try await waitUntil { hasFinished }
        #expect(store.state.phase == .failed("No Debug build of App in this checkout. Use Build or Build & Run first."))
        #expect(harness.lastActivity?.title == "Launch failed")
        #expect(harness.lastActivity?.outcome == .failure)
    }

    @Test func runLastBuildOfABranchWithoutACheckoutLogsAndDoesNotStart() {
        store.pin(branch: "feature/ABC-123-short-title")

        store.runLastBuild()

        #expect(store.isRunning == false)
        #expect(harness.lastActivity?.title == "feature/ABC-123-short-title has no checkout yet")
        #expect(harness.spies.build.calls.isEmpty)
    }

    @Test func attachLastBuildOnADeviceLogsAndDoesNotStart() {
        harness.simulators.groups = [SimulatorGroup(runtime: SimulatorGroup.devicesTitle, simulators: [SimulatorSample.device])]
        store.selectTarget(id: SimulatorSample.device.id)

        store.attachLastBuild()

        #expect(store.isRunning == false)
        #expect(harness.lastActivity?.title == "Attach Last Build is not available on a physical device yet")
    }

    @Test func refreshLastBuildAsksForTheSourceAndTheTargetPlatform() {
        let found = LastBuild(product: product, builtAt: Date(timeIntervalSince1970: 1_800_000_000))
        harness.spies.build.lastBuildResult = found

        store.refreshLastBuild()

        #expect(store.lastBuild == found)
        #expect(harness.spies.build.calls == [.lastBuild(projectPath: ProjectSample.path, scheme: "App", configuration: "Debug", isPhysicalDevice: false)])
    }

    @Test func refreshLastBuildWithoutATargetClearsIt() {
        harness.spies.build.lastBuildResult = LastBuild(product: product, builtAt: .now)
        store.refreshLastBuild()
        harness.simulators.groups = []

        store.refreshLastBuild()

        #expect(store.lastBuild == nil)
    }

    @Test func lastBuiltAppPathFollowsTheTargetPlatform() {
        harness.simulators.groups = [SimulatorGroup(runtime: SimulatorGroup.devicesTitle, simulators: [SimulatorSample.device])]
        store.selectTarget(id: SimulatorSample.device.id)

        _ = store.lastBuiltAppPath()
        _ = store.lastBuiltAppPath(isPhysicalDevice: false)

        #expect(harness.spies.build.lastBuiltAppPathPlatforms == [true, false])
    }
}
