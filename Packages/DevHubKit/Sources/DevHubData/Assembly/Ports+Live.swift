import Foundation
import DevHubDomain

extension Ports {

    package static func live(shell: ShellRunner) -> Ports {
        let derivedData = XcodeDerivedDataRepository(shell: shell)
        let productLocator = ProductLocator(derivedData: derivedData)
        let simulators = SimctlSimulatorRepository(shell: shell)
        let attacher = AccessibilityXcodeAttacher(shell: shell)
        let build = XcodeBuildRepository(shell: shell, productLocator: productLocator)
        let worktrees = ShellWorktreeRepository(shell: shell)
        let git = ShellGitRepository(shell: shell, worktrees: worktrees)
        let home = FileManager.default.homeDirectoryForCurrentUser
        let tools = PathToolLocator()
        let screenState = SystemScreenStateRepository()
        return Ports(
            usage: AnthropicUsageRepository(credentialsReader: ClaudeCredentialsReader(shell: shell)),
            copilotUsage: GitHubCopilotUsageRepository(tokenReader: CopilotTokenReader(shell: shell, tools: tools)),
            simulators: simulators,
            devices: DevicectlDeviceRepository(shell: shell, scratch: FileManager.default.temporaryDirectory.appendingPathComponent("DevHub-devicectl", isDirectory: true)),
            build: build,
            testRuns: XcodeTestRepository(shell: shell, resultsFolder: FileManager.default.temporaryDirectory.appendingPathComponent("DevHub-tests", isDirectory: true)),
            worktrees: worktrees,
            launcher: SimctlAppLaunchRepository(shell: shell),
            git: git,
            changes: ShellGitChangesRepository(shell: shell),
            logs: SimctlAppLogRepository(shell: shell),
            mockServer: NWMockServerRepository(session: .mockForwarding()),
            mockSets: FileMockSetRepository(root: home.appendingPathComponent(".devhub/mocks", isDirectory: true)),
            networkSource: ScriptNetworkSourceRepository(scripts: ShellScriptRunner(shell: shell)),
            messaging: SimctlMessagingRepository(shell: shell),
            codeHost: RoutingCodeHostRepository(
                gitHub: GhPullRequestRepository(client: GhClient(shell: shell)),
                gitLab: GlabPullRequestRepository(client: GlabClient(shell: shell))
            ),
            ci: CircleCIRepository(client: CircleCIClient(shell: shell), downloadsFolder: home.appendingPathComponent("Downloads", isDirectory: true)),
            aiSessions: CompositeAISessionRepository(repositories: [
                ClaudeTranscriptSessionRepository(root: home.appendingPathComponent(".claude/projects", isDirectory: true)),
                CopilotSessionRepository(root: home.appendingPathComponent(".copilot/session-state", isDirectory: true))
            ]),
            derivedData: derivedData,
            opener: ShellWorkspaceOpener(shell: shell),
            attacher: attacher,
            projectDetector: XcodeProjectDetector(),
            reviewPrompts: FileReviewPromptRepository(root: home.appendingPathComponent(".devhub/prompts", isDirectory: true)),
            aiSessionFolders: FileAISessionFolderRepository(root: home.appendingPathComponent(".devhub/sessions", isDirectory: true)),
            textFiles: FileTextRepository(scratchRoot: home.appendingPathComponent(".devhub/scratch", isDirectory: true)),
            config: FileConfigRepository(home: home, pollInterval: .seconds(2)),
            scripts: ShellScriptRunner(shell: shell),
            commandLine: ShellCommandLineRunner(shell: shell, chunkInterval: .milliseconds(100)),
            tools: tools,
            notifications: SystemUserNotificationRepository(),
            sleep: IOKitSleepPreventer(),
            simulatorSettings: SimctlSettingsRepository(shell: shell),
            xcodes: SpotlightXcodeInstallationRepository(shell: shell),
            toolEnvironment: ShellToolEnvironmentRepository(state: shell.developerDir),
            crashes: FileCrashReportRepository(root: home.appendingPathComponent("Library/Logs/DiagnosticReports", isDirectory: true)),
            appData: SimctlAppDataRepository(shell: shell),
            aiText: ShellAITextRepository(shell: shell, folder: FileManager.default.temporaryDirectory.appendingPathComponent("DevHub/AI", isDirectory: true), home: home),
            diskCleanup: XcodeDiskCleanupRepository(shell: shell, home: home, derivedDataRoot: derivedData.root),
            listeningPorts: LsofListeningPortRepository(shell: shell, ownProcessID: ProcessInfo.processInfo.processIdentifier, timeZone: .current),
            devEnvironment: ShellDevEnvironmentRepository(
                shell: shell,
                loginShell: LoginShellVariables(shell: shell, environment: ["PATH": "/usr/bin:/bin:/usr/sbin:/sbin"], timeout: DevEnvironmentToolPolicy.loginShellTimeout),
                scripts: ShellScriptRunner(shell: shell),
                tools: tools,
                files: DevEnvironmentFileReader(root: "", home: home.path),
                processEnvironment: ProcessInfo.processInfo.environment
            ),
            clipboard: SystemClipboardRepository(pasteboardName: SystemClipboardRepository.generalPasteboard, screen: screenState, interval: 1, limits: .standard, frontApp: SystemClipboardRepository.frontmostApp),
            clipboardHistory: FileClipboardHistoryRepository(
                permanentRoot: home.appendingPathComponent("Library/Application Support/DevHub Generic/Clipboard", isDirectory: true),
                temporaryRoot: FileManager.default.temporaryDirectory.appendingPathComponent("DevHubClipboard", isDirectory: true),
                limits: .standard,
                pause: FileClipboardHistoryRepository.sleep,
                now: Date.init,
                makeID: { UUID().uuidString }
            ),
            projectDependencies: FileProjectDependencyRepository { derivedData.folder(forCheckout: $0) },
            media: AVMediaRepository(chromes: DeviceChromeLocator(
                devicesRoot: ContainerLocator.defaultDevicesRoot,
                deviceTypeRoots: [
                    URL(fileURLWithPath: "/Library/Developer/CoreSimulator/Profiles/DeviceTypes"),
                    URL(fileURLWithPath: "/Applications/Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/Library/Developer/CoreSimulator/Profiles/DeviceTypes"),
                ],
                chromeRoot: URL(fileURLWithPath: "/Library/Developer/DeviceKit/Chrome")
            )),
            videoCompression: FFmpegVideoCompressionRepository(shell: shell, tools: tools),
            updates: FileUpdateRepository(shell: shell, supportFolder: home.appendingPathComponent("Library/Application Support/DevHub Generic", isDirectory: true)),
            redactionWords: FileRedactionWordsRepository(file: home.appendingPathComponent(".devhub/anonymity-denylist.txt")),
            tracker: JiraIssueRepository(
                client: JiraClient(
                    shell: shell,
                    executable: "jira",
                    environment: JiraShellEnvironment(variables: LoginShellVariables(shell: shell, environment: [:], timeout: .seconds(10)))
                ),
                tools: tools,
                configFile: home.appendingPathComponent(".config/.jira/.config.yml").path
            ),
            aiActivity: FileAIActivityRepository(
                claudeSessions: home.appendingPathComponent(".claude/sessions", isDirectory: true),
                claudeProjects: home.appendingPathComponent(".claude/projects", isDirectory: true),
                copilotSessions: home.appendingPathComponent(".copilot/session-state", isDirectory: true),
                screen: screenState,
                processes: SystemAIActivityProcessProbe(),
                pause: { try await FileAIActivityRepository.sleep($0, tolerance: $1) },
                timeZone: .current
            ),
            screenState: screenState
        )
    }
}
