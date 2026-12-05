import Foundation
import DevHubDomain
import DevHubUI

@MainActor
package final class PresentationAssembly {
    let commandLog: CommandLog
    let events: AppEvents
    let session: ProjectSession
    let config: ConfigStore
    let navigator: Navigator
    let activity: ActivityLog
    let operations: OperationLog
    let toaster: Toaster
    let notifier: Notifier
    let doctor: DoctorStore
    let xcodes: XcodeSelectionStore
    let keepAwake: KeepAwakeStore
    let hints: HintCenter
    let output: OutputPanelState
    let layout: WindowLayout
    package let settings: SettingsStore
    let workspace: WorkspaceActions
    let usage: UsageStore
    let usageAlerts: UsageAlertStore
    let worktrees: WorktreesStore
    let git: GitStore
    let workContext: WorkContext
    let branchMarks: BranchMarksStore
    let branchOwnership: GitBranchOwnershipStore
    let scriptList: ScriptListStore
    let changes: GitChangesStore
    let hiddenFiles: GitHiddenFilesStore
    let history: CommitHistoryStore
    let codeHostRemote: CodeHostRemote
    let ciProjects: CIProjectResolver
    let flakyTests: FlakyTestLedger
    let ciHistory: CIWorkflowHistory
    let ciAutoRerun: CIAutoRerunStore
    let pullRequestHiddenFiles: PullRequestHiddenFiles
    let pullRequestReviews: PullRequestReviewMemory
    let ciBranchRuns: CIBranchRunsStore
    let branchStatus: BranchStatusStore
    let pullRequests: PullRequestsStore
    let openPullRequests: OpenPullRequestsStore
    let ciWatch: CIWatchStore
    let ciDiagnostics: CIDiagnosticsStore
    let supportBundle: SupportBundleStore
    let appCrash: AppCrashStore
    let inbox: InboxStore
    let newPullRequest: NewPullRequestStore
    let pullRequestDetails: PullRequestDetailStore
    let pullRequestPeople: PullRequestPeopleStore
    let pullRequestSubscriptions: PullRequestSubscriptionsStore
    let aiText: AITextStore
    let simulators: SimulatorsStore
    let identity: IdentityStore
    let build: BuildStore
    let testRuns: TestRunsStore
    let simulatorStatuses: SimulatorStatusStore
    let configActions: ConfigActionsStore
    let logs: LogsStore
    let crashes: CrashReportsStore
    let mockSets: MockSetsStore
    let mockServer: MockServerStore
    let network: NetworkStore
    let messaging: MessagingStore
    let simulatorQA: SimulatorQAStore
    let media: MediaStore
    let appData: AppDataStore
    let diskCleanup: DiskCleanupStore
    let listeningPorts: ListeningPortsStore
    let devEnvironment: DevEnvironmentStore
    let clipboard: ClipboardStore
    let projectDependencies: ProjectDependenciesStore
    let videoCompression: VideoCompressionStore
    let tickets: TicketsStore
    let aiSessions: AISessionsStore
    let aiLaunch: AILaunchStore
    let aiActivity: AIActivityStore
    let updates: UpdateStore
    let commandLine: CommandLineStore
    let appActions: AppActions

    package init(
        ports: Ports,
        useCases: UseCases,
        store: any KeyValueStore,
        commandLog: CommandLog,
        projects: [Project],
        selectedProjectID: Project.ID?,
        settings initialSettings: AppSettings,
        recentEvents: [ActivityEvent]
    ) {
        self.commandLog = commandLog
        events = AppEvents()
        session = ProjectSession(projects: projects, selectedProjectID: selectedProjectID, store: store, events: events, detector: ports.projectDetector)
        config = ConfigStore(repository: ports.config, session: session, events: events)
        navigator = Navigator(store: store, customTabs: config)
        activity = ActivityLog(events: recentEvents, store: store)
        operations = OperationLog()
        toaster = Toaster(write: PasteboardWriter.write)
        hints = HintCenter()
        output = OutputPanelState(store: store, events: events)
        layout = WindowLayout(store: store)
        settings = SettingsStore(values: initialSettings, store: store)
        workspace = WorkspaceActions(settings: settings, activity: activity, opener: ports.opener, files: ports.textFiles)
        notifier = Notifier(repository: ports.notifications, settings: settings, activity: activity)
        xcodes = XcodeSelectionStore(repository: ports.xcodes, environment: ports.toolEnvironment, session: session, config: config, activity: activity, events: events)
        keepAwake = KeepAwakeStore(preventer: ports.sleep, activity: activity, store: store)
        usage = UsageStore(repository: ports.usage, copilotRepository: ports.copilotUsage)
        usage.providers = initialSettings.usageProviders
        settings.onUsageProvidersChange = { [usage] in usage.providers = $0 }
        usageAlerts = UsageAlertStore(store: store, activity: activity, deliver: { [notifier] in notifier.notify($0) }, now: { .now })
        usage.onRead = { [usageAlerts] in usageAlerts.check(claude: $0, copilot: $1) }
        worktrees = WorktreesStore(
            repository: ports.worktrees,
            derivedData: ports.derivedData,
            removeWorktree: useCases.removeWorktree,
            cleanFinishedWorktrees: useCases.cleanFinishedWorktrees,
            createWorktree: useCases.createWorktree,
            session: session,
            config: config,
            activity: activity,
            operations: operations,
            events: events
        )
        codeHostRemote = CodeHostRemote(git: ports.git, worktrees: worktrees, events: events)
        workContext = WorkContext(session: session, worktrees: worktrees, remote: codeHostRemote, activity: activity, events: events, store: store)
        git = GitStore(
            repository: ports.git,
            updateBranch: useCases.updateBranch,
            updateBaseBranch: useCases.updateBaseBranch,
            checkOutRemoteBranch: useCases.checkOutRemoteBranch,
            rebaseOnBaseBranch: useCases.rebaseOnBase,
            switchBranch: useCases.switchBranch,
            pushCurrentBranch: useCases.pushCurrentBranch,
            worktrees: worktrees,
            context: workContext,
            activity: activity,
            operations: operations,
            events: events,
            store: store
        )
        branchMarks = BranchMarksStore(session: session, events: events, store: store)
        branchOwnership = GitBranchOwnershipStore(repository: ports.git, codeHost: ports.codeHost, remote: codeHostRemote, checkout: workContext, session: session, activity: activity, events: events, store: store)
        scriptList = ScriptListStore(session: session, events: events, store: store)
        changes = GitChangesStore(
            repository: ports.changes,
            git: ports.git,
            discardChange: useCases.discardChange,
            commitChanges: useCases.commit,
            checkout: workContext,
            activity: activity,
            operations: operations,
            events: events
        )
        hiddenFiles = GitHiddenFilesStore(
            repository: ports.changes,
            git: ports.git,
            trackHiddenFile: useCases.trackHiddenFile,
            checkout: workContext,
            activity: activity,
            operations: operations,
            events: events
        )
        history = CommitHistoryStore(repository: ports.changes, checkout: workContext, activity: activity, events: events, store: store)
        doctor = DoctorStore(checkTools: useCases.checkTools, attacher: ports.attacher, repository: ports.codeHost, remote: codeHostRemote)
        ciProjects = CIProjectResolver(config: config, worktrees: worktrees, remote: codeHostRemote, tools: ports.tools, events: events)
        flakyTests = FlakyTestLedger(session: session, events: events, store: store)
        ciHistory = CIWorkflowHistory(session: session, ledger: flakyTests, events: events, store: store)
        ciBranchRuns = CIBranchRunsStore(ci: ports.ci, projects: ciProjects, checkout: workContext, activity: activity, operations: operations, notifier: notifier, events: events, basePollInterval: .seconds(300))
        pullRequestHiddenFiles = PullRequestHiddenFiles(session: session, events: events, store: store)
        pullRequestReviews = PullRequestReviewMemory(session: session, settings: settings, events: events, store: store, now: { .now })
        openPullRequests = OpenPullRequestsStore(repository: ports.codeHost, remote: codeHostRemote, session: session, checkout: workContext, settings: settings, activity: activity, notifier: notifier, events: events, store: store, now: { .now })
        pullRequests = PullRequestsStore(repository: ports.codeHost, remote: codeHostRemote, openRequests: openPullRequests, checkout: workContext, activity: activity, operations: operations, events: events, store: store)
        branchStatus = BranchStatusStore(
            repository: ports.codeHost,
            remote: codeHostRemote,
            worktrees: worktrees,
            openRequests: openPullRequests,
            checkout: workContext,
            ciRuns: ciBranchRuns,
            events: events,
            now: { .now }
        )
        pullRequestPeople = PullRequestPeopleStore(repository: ports.codeHost, remote: codeHostRemote, activity: activity, operations: operations, events: events)
        pullRequestSubscriptions = PullRequestSubscriptionsStore(repository: ports.codeHost, remote: codeHostRemote, openRequests: openPullRequests, session: session, store: store, activity: activity, events: events)
        aiText = AITextStore(
            repository: ports.aiText,
            changes: ports.changes,
            git: ports.git,
            checkout: workContext,
            remote: codeHostRemote,
            settings: settings,
            operations: operations,
            activity: activity,
            events: events
        )
        ciWatch = CIWatchStore(
            repository: ports.codeHost,
            ci: ports.ci,
            projects: ciProjects,
            remote: codeHostRemote,
            openRequests: openPullRequests,
            session: session,
            activity: activity,
            notifier: notifier,
            events: events,
            store: store,
            pollInterval: .seconds(60)
        )
        ciDiagnostics = CIDiagnosticsStore(
            ci: ports.ci,
            words: ports.redactionWords,
            files: ports.textFiles,
            commandLog: commandLog,
            config: config,
            projects: ciProjects,
            checkout: workContext,
            openRequests: openPullRequests,
            activity: activity,
            toaster: toaster,
            home: FileManager.default.homeDirectoryForCurrentUser.path,
            appVersion: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "",
            now: { .now },
            chooseFile: { FolderPicker.saveFile(suggestedName: $0, prompt: "Save", message: "A text file for a bug report. Project names, branches and logins are replaced.") }
        )
        let appIdentity = AppIdentity(
            version: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "",
            systemVersion: ProcessInfo.processInfo.operatingSystemVersionString,
            processName: ProcessInfo.processInfo.processName,
            bundleID: Bundle.main.bundleIdentifier,
            home: FileManager.default.homeDirectoryForCurrentUser.path
        )
        supportBundle = SupportBundleStore(
            settings: settings,
            session: session,
            config: config,
            checkTools: useCases.checkTools,
            ci: ports.ci,
            projects: ciProjects,
            crashes: ports.crashes,
            words: ports.redactionWords,
            files: ports.textFiles,
            commandLog: commandLog,
            checkout: workContext,
            openRequests: openPullRequests,
            activity: activity,
            toaster: toaster,
            app: appIdentity,
            now: { .now },
            chooseFile: { FolderPicker.saveFile(suggestedName: $0, prompt: "Save", message: "A text file for a bug report. Links, e-mails, tokens, paths and project names are replaced.") }
        )
        appCrash = AppCrashStore(crashes: ports.crashes, words: ports.redactionWords, activity: activity, toaster: toaster, store: store, app: appIdentity, now: { .now })
        inbox = InboxStore(repository: ports.codeHost, remote: codeHostRemote, activity: activity, notifier: notifier, events: events)
        ciAutoRerun = CIAutoRerunStore(
            repository: ports.codeHost,
            ci: ports.ci,
            projects: ciProjects,
            history: ciHistory,
            remote: codeHostRemote,
            session: session,
            activity: activity,
            notifier: notifier,
            events: events,
            store: store
        )
        pullRequestDetails = PullRequestDetailStore(
            repository: ports.codeHost,
            ci: ports.ci,
            remote: codeHostRemote,
            prompts: ports.reviewPrompts,
            projects: ciProjects,
            history: ciHistory,
            autoRerun: ciAutoRerun,
            hiddenFiles: pullRequestHiddenFiles,
            reviews: pullRequestReviews,
            activity: activity,
            operations: operations,
            ciPollInterval: .seconds(30),
            events: events
        )
        newPullRequest = NewPullRequestStore(
            git: ports.git,
            codeHost: ports.codeHost,
            createPullRequest: useCases.createPullRequest,
            checkout: workContext,
            branches: git,
            remote: codeHostRemote,
            activity: activity,
            events: events
        )
        simulators = SimulatorsStore(repository: ports.simulators, devices: ports.devices, activity: activity, operations: operations, events: events, store: store)
        identity = IdentityStore(
            repository: ports.launcher,
            devices: ports.devices,
            launchInstalledApp: useCases.launchInstalledApp,
            session: session,
            config: config,
            simulators: simulators,
            attacher: ports.attacher,
            activity: activity,
            events: events,
            store: store
        )
        build = BuildStore(
            repository: ports.build,
            buildAndRun: useCases.buildAndRun,
            lastBuildRun: useCases.runLastBuild,
            commandRun: useCases.commandRun,
            prepareCheckout: useCases.prepareBuildCheckout,
            config: config,
            session: session,
            worktrees: worktrees,
            checkout: workContext,
            simulators: simulators,
            identity: identity,
            attacher: ports.attacher,
            activity: activity,
            notifier: notifier,
            events: events,
            store: store,
            prompts: ports.reviewPrompts
        )
        identity.use(build: build)
        testRuns = TestRunsStore(runTests: useCases.runTests, tests: ports.testRuns, build: build, worktrees: worktrees, config: config, activity: activity, notifier: notifier, events: events, prompts: ports.reviewPrompts)
        simulatorStatuses = SimulatorStatusStore(
            readStatus: useCases.readSimulatorStatus,
            config: config,
            session: session,
            simulators: simulators,
            build: build,
            codeHosts: codeHostRemote,
            launcher: ports.launcher,
            events: events,
            settleDelay: .seconds(3)
        )
        configActions = ConfigActionsStore(
            config: config,
            scripts: ports.scripts,
            tools: ports.tools,
            session: session,
            checkout: workContext,
            worktrees: worktrees,
            codeHosts: codeHostRemote,
            build: build,
            simulators: simulators,
            launcher: ports.launcher,
            workspace: workspace,
            toaster: toaster,
            activity: activity,
            operations: operations,
            notifier: notifier,
            events: events,
            store: store,
            appVersion: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "",
            home: FileManager.default.homeDirectoryForCurrentUser.path
        )
        logs = LogsStore(repository: ports.logs, session: session, config: config, simulators: simulators, identity: identity, activity: activity, store: store)
        crashes = CrashReportsStore(repository: ports.crashes, prompts: ports.reviewPrompts, activity: activity, notifier: notifier, events: events)
        mockSets = MockSetsStore(repository: ports.mockSets, session: session, config: config, activity: activity, events: events)
        mockServer = MockServerStore(
            relaunch: useCases.relaunchWithMocks,
            server: ports.mockServer,
            session: session,
            simulators: simulators,
            identity: identity,
            build: build,
            config: config,
            sets: mockSets,
            activity: activity,
            events: events,
            store: store
        )
        network = NetworkStore(
            followNetworkSource: useCases.followNetworkSource,
            scriptEnvironment: SimulatorScriptEnvironment(config: config, session: session, build: build, codeHosts: codeHostRemote, launcher: ports.launcher),
            config: config,
            session: session,
            simulators: simulators,
            mockTraffic: mockServer,
            activity: activity,
            events: events,
            store: store
        )
        messaging = MessagingStore(repository: ports.messaging, session: session, identity: identity, activity: activity, operations: operations, events: events, store: store)
        simulatorQA = SimulatorQAStore(repository: ports.simulatorSettings, media: ports.media, store: store, activity: activity, operations: operations, screenshotFolder: "~/Desktop", now: { .now })
        media = MediaStore(repository: ports.media, operations: operations, activity: activity)
        appData = AppDataStore(repository: ports.appData, operations: operations, activity: activity, events: events)
        diskCleanup = DiskCleanupStore(repository: ports.diskCleanup, operations: operations, activity: activity)
        listeningPorts = ListeningPortsStore(
            repository: ports.listeningPorts,
            stopProcess: useCases.stopListeningProcess,
            activity: activity,
            owners: { [session, worktrees] in ListeningPortOwnerMapper.owners(projects: session.projects, worktrees: worktrees.worktrees) },
            wait: { try await Task.sleep(for: $0) }
        )
        devEnvironment = DevEnvironmentStore(repository: ports.devEnvironment, activity: activity, now: { .now })
        clipboard = ClipboardStore(clipboard: ports.clipboard, history: ports.clipboardHistory, store: store, activity: activity)
        projectDependencies = ProjectDependenciesStore(repository: ports.projectDependencies, checkout: workContext, config: config, activity: activity, events: events)
        videoCompression = VideoCompressionStore(repository: ports.videoCompression, store: store, activity: activity, notifier: notifier, toaster: toaster, now: { .now })
        tickets = TicketsStore(repository: ports.tracker, config: config, activity: activity, toaster: toaster, events: events, store: store, now: { .now })
        aiSessions = AISessionsStore(repository: ports.aiSessions, session: session, worktrees: worktrees, store: store)
        aiLaunch = AILaunchStore(
            startAISession: useCases.startAISession,
            folders: ports.aiSessionFolders,
            configFiles: ports.config,
            config: config,
            session: session,
            settings: settings,
            checkouts: worktrees,
            favorites: aiSessions,
            activity: activity,
            operations: operations,
            toaster: toaster,
            workspace: workspace,
            events: events,
            store: store,
            now: { .now },
            makeID: { UUID().uuidString.lowercased() }
        )
        aiActivity = AIActivityStore(repository: ports.aiActivity, activity: activity, notifier: notifier, events: events)
        settings.onTracksAISessionsChange = { [aiActivity] in aiActivity.setTracking($0) }
        aiSessions.connect(activity: aiActivity)
        keepAwake.connect(events: events, settings: settings, ai: aiActivity, wait: { try await Task.sleep(for: $0, tolerance: .seconds(6)) })
        updates = UpdateStore(repository: ports.updates, toaster: toaster, activity: activity, checkInterval: .seconds(300), statusInterval: .seconds(1), now: { .now })
        commandLine = CommandLineStore(
            runner: ports.commandLine,
            environment: CommandLineEnvironment(
                config: config,
                session: session,
                checkout: workContext,
                worktrees: worktrees,
                build: build,
                codeHosts: codeHostRemote,
                simulators: simulators,
                appVersion: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "",
                home: FileManager.default.homeDirectoryForCurrentUser.path
            ),
            activity: activity,
            events: events,
            store: store,
            now: { .now }
        )
        appActions = AppActions(
            navigator: navigator,
            build: build,
            testRuns: testRuns,
            git: git,
            context: workContext,
            pullRequests: pullRequests,
            openPullRequests: openPullRequests,
            pullRequestSubscriptions: pullRequestSubscriptions,
            inbox: inbox,
            newPullRequest: newPullRequest,
            pullRequestDetails: pullRequestDetails,
            worktrees: worktrees,
            identity: identity,
            logs: logs,
            crashes: crashes,
            session: session,
            config: config,
            workspace: workspace,
            aiLaunch: aiLaunch,
            videoCompression: videoCompression,
            toaster: toaster,
            output: output,
            commandLine: commandLine
        )
        Task { [aiLaunch] in
            await aiLaunch.cleanOldSessions()
        }
    }
}
