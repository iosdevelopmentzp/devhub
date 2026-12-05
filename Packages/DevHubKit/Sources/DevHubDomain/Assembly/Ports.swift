import Foundation

package struct Ports: Sendable {
    package let usage: any ClaudeUsageRepository
    package let copilotUsage: any CopilotUsageRepository
    package let simulators: any SimulatorRepository
    package let devices: any DeviceRepository
    package let build: any BuildRepository
    package let testRuns: any TestRunRepository
    package let worktrees: any WorktreeRepository
    package let launcher: any AppLaunchRepository
    package let git: any GitRepository
    package let changes: any GitChangesRepository
    package let logs: any AppLogRepository
    package let mockServer: any MockServerRepository
    package let mockSets: any MockSetRepository
    package let networkSource: any NetworkSourceRepository
    package let messaging: any SimulatorMessagingRepository
    package let codeHost: any CodeHostRepository
    package let ci: any CIRepository
    package let aiSessions: any AISessionRepository
    package let derivedData: any DerivedDataRepository
    package let opener: any WorkspaceOpening
    package let attacher: any XcodeAttaching
    package let projectDetector: any ProjectDetecting
    package let reviewPrompts: any ReviewPromptRepository
    package let aiSessionFolders: any AISessionFolderRepository
    package let textFiles: any TextFileRepository
    package let config: any ConfigRepository
    package let scripts: any ScriptRunning
    package let commandLine: any CommandLineRunning
    package let tools: any ToolLocating
    package let notifications: any UserNotificationRepository
    package let sleep: any SleepPreventing
    package let simulatorSettings: any SimulatorSettingsRepository
    package let xcodes: any XcodeInstallationRepository
    package let toolEnvironment: any ToolEnvironmentRepository
    package let crashes: any CrashReportRepository
    package let appData: any AppDataRepository
    package let aiText: any AITextRepository
    package let diskCleanup: any DiskCleanupRepository
    package let listeningPorts: any ListeningPortRepository
    package let devEnvironment: any DevEnvironmentRepository
    package let clipboard: any ClipboardRepository
    package let clipboardHistory: any ClipboardHistoryRepository
    package let projectDependencies: any ProjectDependencyRepository
    package let media: any MediaRepository
    package let videoCompression: any VideoCompressionRepository
    package let updates: any UpdateRepository
    package let redactionWords: any RedactionWordsRepository
    package let tracker: any IssueTrackerRepository
    package let aiActivity: any AIActivityRepository
    package let screenState: any ScreenStateRepository

    package init(
        usage: any ClaudeUsageRepository,
        copilotUsage: any CopilotUsageRepository,
        simulators: any SimulatorRepository,
        devices: any DeviceRepository,
        build: any BuildRepository,
        testRuns: any TestRunRepository,
        worktrees: any WorktreeRepository,
        launcher: any AppLaunchRepository,
        git: any GitRepository,
        changes: any GitChangesRepository,
        logs: any AppLogRepository,
        mockServer: any MockServerRepository,
        mockSets: any MockSetRepository,
        networkSource: any NetworkSourceRepository,
        messaging: any SimulatorMessagingRepository,
        codeHost: any CodeHostRepository,
        ci: any CIRepository,
        aiSessions: any AISessionRepository,
        derivedData: any DerivedDataRepository,
        opener: any WorkspaceOpening,
        attacher: any XcodeAttaching,
        projectDetector: any ProjectDetecting,
        reviewPrompts: any ReviewPromptRepository,
        aiSessionFolders: any AISessionFolderRepository,
        textFiles: any TextFileRepository,
        config: any ConfigRepository,
        scripts: any ScriptRunning,
        commandLine: any CommandLineRunning,
        tools: any ToolLocating,
        notifications: any UserNotificationRepository,
        sleep: any SleepPreventing,
        simulatorSettings: any SimulatorSettingsRepository,
        xcodes: any XcodeInstallationRepository,
        toolEnvironment: any ToolEnvironmentRepository,
        crashes: any CrashReportRepository,
        appData: any AppDataRepository,
        aiText: any AITextRepository,
        diskCleanup: any DiskCleanupRepository,
        listeningPorts: any ListeningPortRepository,
        devEnvironment: any DevEnvironmentRepository,
        clipboard: any ClipboardRepository,
        clipboardHistory: any ClipboardHistoryRepository,
        projectDependencies: any ProjectDependencyRepository,
        media: any MediaRepository,
        videoCompression: any VideoCompressionRepository,
        updates: any UpdateRepository,
        redactionWords: any RedactionWordsRepository,
        tracker: any IssueTrackerRepository,
        aiActivity: any AIActivityRepository,
        screenState: any ScreenStateRepository
    ) {
        self.usage = usage
        self.copilotUsage = copilotUsage
        self.simulators = simulators
        self.devices = devices
        self.build = build
        self.testRuns = testRuns
        self.worktrees = worktrees
        self.launcher = launcher
        self.git = git
        self.changes = changes
        self.logs = logs
        self.mockServer = mockServer
        self.mockSets = mockSets
        self.networkSource = networkSource
        self.messaging = messaging
        self.codeHost = codeHost
        self.ci = ci
        self.aiSessions = aiSessions
        self.derivedData = derivedData
        self.opener = opener
        self.attacher = attacher
        self.projectDetector = projectDetector
        self.reviewPrompts = reviewPrompts
        self.aiSessionFolders = aiSessionFolders
        self.textFiles = textFiles
        self.config = config
        self.scripts = scripts
        self.commandLine = commandLine
        self.tools = tools
        self.notifications = notifications
        self.sleep = sleep
        self.simulatorSettings = simulatorSettings
        self.xcodes = xcodes
        self.toolEnvironment = toolEnvironment
        self.crashes = crashes
        self.appData = appData
        self.aiText = aiText
        self.diskCleanup = diskCleanup
        self.listeningPorts = listeningPorts
        self.devEnvironment = devEnvironment
        self.clipboard = clipboard
        self.clipboardHistory = clipboardHistory
        self.projectDependencies = projectDependencies
        self.media = media
        self.videoCompression = videoCompression
        self.updates = updates
        self.redactionWords = redactionWords
        self.tracker = tracker
        self.aiActivity = aiActivity
        self.screenState = screenState
    }
}
