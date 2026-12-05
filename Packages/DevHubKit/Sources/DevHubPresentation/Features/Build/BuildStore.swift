import AppKit
import Observation
import DevHubDomain
import DevHubUI

@MainActor
@Observable
final class BuildStore: BuildLookup {
    private(set) var state = BuildState()
    private(set) var source: BuildSourceChoice = .context
    private(set) var oneRunSource: BuildSourceChoice?
    private(set) var schemes: [String] = []
    private(set) var manualSchemes: [String] = []
    private(set) var schemeSuggestions: [String]?
    private(set) var isLoadingSchemeSuggestions = false
    private(set) var hasLog = false
    private(set) var issues: [BuildIssue] = []
    private(set) var lastBuild: LastBuild?
    @ObservationIgnored private var buildLog = BuildLog(maxLines: 20_000, trimSlack: 2_000)

    @ObservationIgnored let repository: any BuildRepository
    @ObservationIgnored let buildAndRun: BuildAndRunUseCase
    @ObservationIgnored let lastBuildRun: RunLastBuildUseCase
    @ObservationIgnored let commandRun: CommandRunUseCase
    @ObservationIgnored private let prepareCheckout: PrepareBuildCheckoutUseCase
    @ObservationIgnored let config: ConfigStore
    @ObservationIgnored let session: ProjectSession
    @ObservationIgnored let worktrees: any WorktreeLookup
    @ObservationIgnored let checkout: any CheckoutContext
    @ObservationIgnored let simulators: any SimulatorLookup
    @ObservationIgnored let identity: any IdentityLookup
    @ObservationIgnored let attacher: any XcodeAttaching
    @ObservationIgnored let activity: ActivityLog
    @ObservationIgnored private let notifier: Notifier
    @ObservationIgnored let events: AppEvents
    @ObservationIgnored private let store: any KeyValueStore
    @ObservationIgnored private let prompts: any ReviewPromptRepository
    private(set) var lastSourcePath: String?
    @ObservationIgnored private var runOptions: [String: SimulatorRunOptions]
    @ObservationIgnored private var buildTask: Task<Void, Never>?
    @ObservationIgnored private var subscription: SubscriptionToken?
    @ObservationIgnored private let suggestionsTask = RefreshTask()

    private static let targetKey = "simulators.target"
    private static let runOptionsKey = "simulators.runOptions"
    private static let pinKeyPrefix = "build.source."

    init(
        repository: any BuildRepository,
        buildAndRun: BuildAndRunUseCase,
        lastBuildRun: RunLastBuildUseCase,
        commandRun: CommandRunUseCase,
        prepareCheckout: PrepareBuildCheckoutUseCase,
        config: ConfigStore,
        session: ProjectSession,
        worktrees: any WorktreeLookup,
        checkout: any CheckoutContext,
        simulators: any SimulatorLookup,
        identity: any IdentityLookup,
        attacher: any XcodeAttaching,
        activity: ActivityLog,
        notifier: Notifier,
        events: AppEvents,
        store: any KeyValueStore,
        prompts: any ReviewPromptRepository
    ) {
        self.repository = repository
        self.buildAndRun = buildAndRun
        self.lastBuildRun = lastBuildRun
        self.commandRun = commandRun
        self.prepareCheckout = prepareCheckout
        self.config = config
        self.session = session
        self.worktrees = worktrees
        self.checkout = checkout
        self.simulators = simulators
        self.identity = identity
        self.attacher = attacher
        self.activity = activity
        self.notifier = notifier
        self.events = events
        self.store = store
        self.prompts = prompts
        runOptions = store.decode([String: SimulatorRunOptions].self, forKey: Self.runOptionsKey) ?? [:]
        state.scheme = session.selectedProject.scheme
        manualSchemes = loadManualSchemes()
        source = loadPin()
        let savedTarget = store.string(forKey: Self.targetKey)
        state.targetSimulatorID = savedTarget
        if let target = savedTarget {
            loadRunOptions(for: target)
        }
        subscription = events.subscribe { [weak self] event in
            guard let self else { return }
            switch event {
            case .projectChanged:
                source = loadPin()
                oneRunSource = nil
                manualSchemes = loadManualSchemes()
                schemeSuggestions = nil
                Task { await self.refreshSchemes() }
            case .worktreesChanged:
                dropMissingSource()
            case .configChanged:
                Task { await self.refreshSchemes() }
            case .testRunChanged:
                break
            case .branchesChanged, .simulatorsChanged, .commandFailed, .buildStarted, .buildFinished, .appLaunched, .worktreeCheckoutPrepared, .worktreeBootstrapping, .mockSetChanged, .pullRequestsChanged, .pullRequestChecksChanged, .pullRequestReviewed, .appStateReported, .refreshRequested, .aiActivityChanged, .checkoutChanged:
                break
            }
        }
    }

    func setProfile(_ id: LaunchProfile.ID) {
        state.profileID = id
        saveRunOptions()
    }

    var log: [String] {
        buildLog.lines
    }

    // MARK: Options

    func setScheme(_ scheme: String) {
        state.scheme = scheme
        saveRunOptions()
    }

    func setConfiguration(_ configuration: String) {
        state.configuration = configuration
        saveRunOptions()
    }

    func setIncremental(_ incremental: Bool) {
        state.incremental = incremental
        saveRunOptions()
    }

    func setCleanInstall(_ cleanInstall: Bool) {
        state.cleanInstall = cleanInstall
        saveRunOptions()
    }

    // MARK: Manual schemes

    func addScheme(_ name: String) {
        let updated = ManualSchemePolicy.adding(name, to: manualSchemes, visible: effective.schemes)
        guard updated != manualSchemes else { return }
        manualSchemes = updated
        saveManualSchemes()
        if let added = updated.last {
            setScheme(added)
        }
    }

    func removeScheme(_ name: String) {
        guard manualSchemes.contains(name) else { return }
        manualSchemes.removeAll { $0 == name }
        saveManualSchemes()
        guard state.scheme == name else { return }
        setScheme(effective.scheme ?? schemeOptions.first ?? session.selectedProject.scheme)
    }

    func loadSchemeSuggestions() async {
        guard isCommandProject == false else { return }
        isLoadingSchemeSuggestions = true
        await suggestionsTask.run { [weak self] in
            guard let self else { return }
            let listed: [String]
            do {
                listed = try await repository.listedSchemes(projectPath: session.selectedProject.path, container: container)
            } catch let error where (error is CancellationError) == false {
                schemeSuggestions = []
                activity.log("Could not list the schemes of the project", detail: error.localizedDescription, outcome: .failure)
                return
            }
            try Task.checkCancellation()
            schemeSuggestions = listed
        }
        isLoadingSchemeSuggestions = false
    }

    // MARK: Source

    func pin(worktreeID: Worktree.ID) {
        setPin(choice(forCheckout: worktreeID))
    }

    func pin(branch: String) {
        setPin(choice(forBranch: branch))
    }

    func useContext() {
        setPin(.context)
    }

    func choice(forCheckout path: String) -> BuildSourceChoice {
        guard path != worktrees.mainCheckoutPath, worktrees.worktree(atPath: path)?.isMain != true else { return .main }
        return .worktree(path)
    }

    func choice(forBranch branch: String) -> BuildSourceChoice {
        let local = BranchName(branch, remote: worktrees.gitSettings.remote).local
        guard let path = worktrees.checkoutPath(forBranch: local) else { return .branch(local) }
        return choice(forCheckout: path)
    }

    // MARK: Target

    func selectTarget(id: Simulator.ID) {
        guard state.targetSimulatorID != id else { return }
        state.targetSimulatorID = id
        store.set(id, forKey: Self.targetKey)
        loadRunOptions(for: id)
    }

    // MARK: Running

    func refreshSchemes() async {
        let project = session.selectedProject
        schemes = await repository.schemes(projectPath: project.path, container: container)
        let effective = effective
        let saved = state.targetSimulatorID.flatMap { runOptions[$0] }
        if saved == nil, state.configuration != effective.configuration {
            state.configuration = effective.configuration
        }
        guard let scheme = SchemeChoicePolicy.choose(
            available: ManualSchemePolicy.options(visible: effective.schemes, manual: manualSchemes),
            saved: saved?.scheme,
            configured: config.resolved.project.xcode?.scheme,
            current: state.scheme,
            projectDefault: effective.scheme ?? project.scheme
        ) else { return }
        state.scheme = scheme
    }

    enum Goal {
        case build
        case run
        case buildAndAttach
        case runLastBuild
        case attachLastBuild

        var buildsApp: Bool { self == .build || self == .run || self == .buildAndAttach }
        var launchesApp: Bool { self != .build }
        var attachesDebugger: Bool { self == .buildAndAttach || self == .attachLastBuild }
    }

    func run() {
        run(goal: .run, oneRun: nil)
    }

    func runOnce(from oneRun: BuildSourceChoice) {
        run(goal: .run, oneRun: oneRun)
    }

    func buildOnly() {
        run(goal: .build, oneRun: nil)
    }

    func buildAndAttach() {
        guard canAttach(action: "Build & Attach") else { return }
        run(goal: .buildAndAttach, oneRun: nil)
    }

    func runLastBuild() {
        guard canUseLastBuild(action: "Run Last Build") else { return }
        run(goal: .runLastBuild, oneRun: nil)
    }

    func attachLastBuild() {
        guard canUseLastBuild(action: "Attach Last Build"), canAttach(action: "Attach Last Build") else { return }
        run(goal: .attachLastBuild, oneRun: nil)
    }

    func refreshLastBuild() {
        let found = target.flatMap { target in
            isCommandProject ? nil : repository.lastBuild(
                projectPath: sourcePath,
                container: container,
                scheme: state.scheme,
                configuration: state.configuration,
                isPhysicalDevice: target.isPhysical
            )
        }
        guard found != lastBuild else { return }
        lastBuild = found
    }

    func writeFixPrompt() async -> String? {
        guard issues.contains(where: { $0.severity == .error }), let path = lastSourcePath else {
            activity.log("Nothing to fix", detail: "The last build has no compiler error.", outcome: .info)
            return nil
        }
        let prompt = FixPromptBuilder.build(scheme: state.scheme, checkoutName: path.abbreviatingHome, issues: issues)
        do {
            return try await prompts.save(prompt, name: FixPromptBuilder.fileName(forBuildOf: state.scheme))
        } catch {
            activity.log("Cannot write the fix prompt", detail: error.localizedDescription, outcome: .failure)
            return nil
        }
    }

    func cancel() {
        buildTask?.cancel()
    }

    // MARK: Private

    private func run(goal: Goal, oneRun: BuildSourceChoice?) {
        guard let simulator = target, isRunning == false else { return }
        oneRunSource = oneRun
        if state.targetSimulatorID != simulator.id {
            state.targetSimulatorID = simulator.id
            store.set(simulator.id, forKey: Self.targetKey)
        }
        let cleanInstall = willCleanInstall(on: simulator.id)
        let scheme = state.scheme
        let configuration = state.configuration
        let incremental = state.incremental
        let container = container
        let launch = launchPlan(for: simulator.id)
        let profileTitle = profile.map { " · \($0.title)" } ?? ""
        events.post(.buildStarted(simulatorID: simulator.id))
        buildLog.removeAll()
        hasLog = false
        issues = []
        state.phase = .running(step: "Preparing", progress: nil)
        saveRunOptions()
        buildTask = Task { [weak self] in
            guard let self else { return }
            var launchRecord: LaunchRecord?
            do {
                let prepared = goal.buildsApp ? try await prepare(source: oneRun ?? source) : currentCheckout
                try Task.checkCancellation()
                logPrepared(prepared)
                lastSourcePath = prepared.path
                let request = BuildRequest(
                    projectPath: prepared.path,
                    container: container,
                    scheme: scheme,
                    configuration: configuration,
                    incremental: incremental,
                    simulatorUDID: simulator.id,
                    simulatorName: simulator.name,
                    cleanInstall: cleanInstall,
                    launch: launch,
                    attachDebugger: goal.attachesDebugger,
                    launchesApp: goal.launchesApp,
                    isPhysicalDevice: simulator.isPhysical
                )
                for try await event in events(for: request, goal: goal, prepared: prepared, simulator: simulator) {
                    if case .launched(let record) = event {
                        launchRecord = record
                    }
                    handle(event)
                }
                try Task.checkCancellation()
                state.phase = .succeeded(.now, launched: goal.launchesApp)
                let sourceName = prepared.worktreeName ?? prepared.path.abbreviatingHome
                switch goal {
                case .build:
                    activity.log("Built \(scheme)", detail: "\(configuration) · \(sourceName)", outcome: .success, kind: .build, target: .build)
                    notifier.buildFinished(title: "Built \(scheme)", detail: "\(configuration) · \(sourceName)", symbol: .success)
                case .run, .buildAndAttach, .runLastBuild, .attachLastBuild:
                    let title = goal.buildsApp ? "Launched \(scheme)" : "Launched the last build of \(scheme)"
                    activity.log(goal.attachesDebugger ? "\(title), Xcode attached" : title, detail: "\(simulator.name) · \(configuration) · \(sourceName)\(profileTitle)", outcome: .success, kind: .build, target: .build)
                    notifier.buildFinished(title: "Launched \(scheme)", detail: "\(simulator.name) · \(sourceName)", symbol: .launched)
                }
            } catch is CancellationError {
                state.phase = .idle
                activity.log(goal.buildsApp ? "Build cancelled" : "Launch cancelled", detail: scheme, outcome: .info, kind: .build, target: .build)
            } catch {
                logCheckoutFailure(error)
                state.phase = .failed(error.localizedDescription)
                let title = goal.buildsApp ? "Build failed" : "Launch failed"
                activity.log(title, detail: error.localizedDescription, outcome: .failure, kind: .build, target: .build)
                notifier.buildFinished(title: "\(title): \(scheme)", detail: error.localizedDescription, symbol: .failure)
            }
            buildTask = nil
            events.post(.buildFinished(simulatorID: simulator.id, launch: launchRecord))
        }
    }

    private func prepare(source: BuildSourceChoice) async throws -> PrepareBuildCheckoutUseCase.Prepared {
        let prepared = try await prepareCheckout.execute(
            source: source,
            worktrees: worktrees.worktrees,
            mainCheckoutPath: worktrees.mainCheckoutPath,
            contextPath: checkout.checkoutPath,
            projectName: session.selectedProject.name,
            projectPath: session.selectedProject.path,
            baseBranch: worktrees.baseBranch,
            settings: worktrees.gitSettings,
            onStep: { [weak self] step in
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    showPreparationStep(step)
                }
            },
            onBootstrap: { [events] path, isRunning in
                Task { @MainActor in
                    events.post(.worktreeBootstrapping(path: path, isRunning: isRunning))
                }
            }
        )
        if prepared.createdWorktree || prepared.bootstrapped || prepared.worktreeListWasStale {
            events.post(.worktreeCheckoutPrepared)
        }
        return prepared
    }

    private var currentCheckout: PrepareBuildCheckoutUseCase.Prepared {
        let resolution = sourceResolution
        return PrepareBuildCheckoutUseCase.Prepared(
            path: resolution.path,
            worktreeName: resolution.worktreeID == nil ? nil : resolution.label,
            createdWorktree: false,
            bootstrapped: false,
            worktreeListWasStale: false
        )
    }

    private func canUseLastBuild(action title: String) -> Bool {
        guard isCommandProject == false else {
            activity.log("\(title) needs an Xcode project", detail: "This project builds with build.command and run.command.", outcome: .failure)
            return false
        }
        if case .branch(let name) = source, worktrees.checkoutPath(forBranch: name) == nil {
            activity.log("\(name) has no checkout yet", detail: "\(title) needs a build of this branch. Use Build & Run first.", outcome: .failure)
            return false
        }
        return true
    }

    private func canAttach(action title: String) -> Bool {
        guard isCommandProject == false else {
            activity.log("\(title) needs an Xcode project", detail: "This project builds with build.command and run.command.", outcome: .failure)
            return false
        }
        guard target?.isPhysical != true else {
            activity.log("\(title) is not available on a physical device yet", detail: "Launch the app, then attach Xcode by hand.", outcome: .failure)
            return false
        }
        return ensureAccessibility()
    }

    private func showPreparationStep(_ step: String) {
        guard isRunning else { return }
        state.phase = .running(step: step, progress: nil)
    }

    static let issueLimit = 200

    private func handle(_ event: BuildEvent) {
        switch event {
        case .step(let title, let progress):
            if case .running(let current, _) = state.phase, current == title { return }
            state.phase = .running(step: title, progress: progress)
        case .output(let line):
            buildLog.append(line)
            if hasLog == false {
                hasLog = true
            }
        case .launched:
            break
        case .issue(let issue):
            guard issues.count < Self.issueLimit, issues.contains(issue) == false else { return }
            issues.append(issue)
        }
    }


    private func dropMissingSource() {
        guard worktrees.worktrees.isEmpty == false, case .worktree(let path) = source, worktrees.worktrees.contains(where: { $0.path == path }) == false else { return }
        setPin(.context)
        activity.log("Build source follows the context again", detail: "The pinned worktree \((path as NSString).lastPathComponent) is gone", outcome: .info)
    }

    private var pinKey: String {
        "\(Self.pinKeyPrefix)\(session.selectedProjectID)"
    }

    private func loadPin() -> BuildSourceChoice {
        store.decode(BuildSourceChoice.self, forKey: pinKey) ?? .context
    }

    private func setPin(_ pin: BuildSourceChoice) {
        guard pin != source else { return }
        source = pin
        store.encode(pin.isPinned ? pin : nil, forKey: pinKey)
    }

    private func saveRunOptions() {
        guard let target = state.targetSimulatorID else { return }
        let options = SimulatorRunOptions(
            scheme: state.scheme,
            configuration: state.configuration,
            incremental: state.incremental,
            cleanInstall: state.cleanInstall,
            profileID: state.profileID
        )
        guard runOptions[target] != options else { return }
        runOptions[target] = options
        store.encode(runOptions, forKey: Self.runOptionsKey)
    }

    private var manualSchemesKey: String {
        "build.manualSchemes.\(session.selectedProjectID)"
    }

    private func loadManualSchemes() -> [String] {
        store.decode([String].self, forKey: manualSchemesKey) ?? []
    }

    private func saveManualSchemes() {
        store.encode(manualSchemes.isEmpty ? nil : manualSchemes, forKey: manualSchemesKey)
    }

    func savedProfileID(for id: Simulator.ID) -> LaunchProfile.ID? {
        runOptions[id]?.profileID
    }

    private func loadRunOptions(for id: Simulator.ID) {
        guard let options = runOptions[id] else { return }
        if schemes.isEmpty || schemes.contains(options.scheme) || manualSchemes.contains(options.scheme) {
            state.scheme = options.scheme
        }
        state.configuration = options.configuration
        state.incremental = options.incremental
        state.cleanInstall = options.cleanInstall
        state.profileID = options.profileID
    }
}
