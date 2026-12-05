import Foundation
import DevHubDomain

extension Ports {

    package static func mock() -> Ports {
        Ports(
            usage: MockClaudeUsageRepository(),
            copilotUsage: MockCopilotUsageRepository(),
            simulators: MockSimulatorRepository(),
            devices: MockDeviceRepository(),
            build: MockBuildRepository(),
            testRuns: MockTestRunRepository(),
            worktrees: MockWorktreeRepository(),
            launcher: MockAppLaunchRepository(),
            git: MockGitRepository(),
            changes: MockGitChangesRepository(),
            logs: MockAppLogRepository(),
            mockServer: MockLocalServerRepository(),
            mockSets: MockSetStoreRepository(),
            networkSource: MockNetworkSourceRepository(),
            messaging: MockSimulatorMessagingRepository(),
            codeHost: MockCodeHostRepository(),
            ci: MockCIRepository(),
            aiSessions: MockAISessionRepository(),
            derivedData: MockDerivedDataRepository(),
            opener: MockWorkspaceOpener(),
            attacher: MockXcodeAttacher(),
            projectDetector: MockProjectDetector(),
            reviewPrompts: MockReviewPromptRepository(),
            aiSessionFolders: MockAISessionFolderRepository(),
            textFiles: MockTextFileRepository(),
            config: MockConfigRepository(),
            scripts: MockScriptRunner(),
            commandLine: MockCommandLineRunner(),
            tools: MockToolLocator(),
            notifications: MockUserNotificationRepository(),
            sleep: MockSleepPreventer(),
            simulatorSettings: MockSimulatorSettingsRepository(),
            xcodes: MockXcodeInstallationRepository(),
            toolEnvironment: MockToolEnvironmentRepository(),
            crashes: MockCrashReportRepository(),
            appData: MockAppDataRepository(),
            aiText: MockAITextRepository(),
            diskCleanup: MockDiskCleanupRepository(),
            listeningPorts: MockListeningPortRepository(),
            devEnvironment: MockDevEnvironmentRepository(),
            clipboard: MockClipboardRepository(),
            clipboardHistory: MockClipboardHistoryRepository(),
            media: MockMediaRepository(),
            videoCompression: MockVideoCompressionRepository(),
            updates: MockUpdateRepository(),
            redactionWords: MockRedactionWordsRepository(),
            tracker: MockIssueTrackerRepository(),
            aiActivity: MockAIActivityRepository(),
            screenState: MockScreenStateRepository()
        )
    }
}
