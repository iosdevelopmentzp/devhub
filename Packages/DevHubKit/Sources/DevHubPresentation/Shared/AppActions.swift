import Foundation
import Observation
import DevHubDomain
import DevHubUI

@MainActor
@Observable
final class AppActions {
    @ObservationIgnored private let navigator: Navigator
    @ObservationIgnored private let build: BuildStore
    @ObservationIgnored private let testRuns: TestRunsStore
    @ObservationIgnored private let git: GitStore
    @ObservationIgnored private let context: WorkContext
    @ObservationIgnored private let pullRequests: PullRequestsStore
    @ObservationIgnored private let openPullRequests: OpenPullRequestsStore
    @ObservationIgnored private let pullRequestSubscriptions: PullRequestSubscriptionsStore
    @ObservationIgnored private let inbox: InboxStore
    @ObservationIgnored private let newPullRequest: NewPullRequestStore
    @ObservationIgnored private let pullRequestDetails: PullRequestDetailStore
    @ObservationIgnored private let worktrees: WorktreesStore
    @ObservationIgnored private let identity: IdentityStore
    @ObservationIgnored private let logs: LogsStore
    @ObservationIgnored private let crashes: CrashReportsStore
    @ObservationIgnored private let session: ProjectSession
    @ObservationIgnored private let config: ConfigStore
    @ObservationIgnored private let workspace: WorkspaceActions
    @ObservationIgnored private let aiLaunch: AILaunchStore
    @ObservationIgnored private let videoCompression: VideoCompressionStore
    @ObservationIgnored private let toaster: Toaster
    @ObservationIgnored private let output: OutputPanelState
    @ObservationIgnored private let commandLine: CommandLineStore

    init(
        navigator: Navigator,
        build: BuildStore,
        testRuns: TestRunsStore,
        git: GitStore,
        context: WorkContext,
        pullRequests: PullRequestsStore,
        openPullRequests: OpenPullRequestsStore,
        pullRequestSubscriptions: PullRequestSubscriptionsStore,
        inbox: InboxStore,
        newPullRequest: NewPullRequestStore,
        pullRequestDetails: PullRequestDetailStore,
        worktrees: WorktreesStore,
        identity: IdentityStore,
        logs: LogsStore,
        crashes: CrashReportsStore,
        session: ProjectSession,
        config: ConfigStore,
        workspace: WorkspaceActions,
        aiLaunch: AILaunchStore,
        videoCompression: VideoCompressionStore,
        toaster: Toaster,
        output: OutputPanelState,
        commandLine: CommandLineStore
    ) {
        self.navigator = navigator
        self.build = build
        self.testRuns = testRuns
        self.git = git
        self.context = context
        self.pullRequests = pullRequests
        self.openPullRequests = openPullRequests
        self.pullRequestSubscriptions = pullRequestSubscriptions
        self.inbox = inbox
        self.newPullRequest = newPullRequest
        self.pullRequestDetails = pullRequestDetails
        self.worktrees = worktrees
        self.identity = identity
        self.logs = logs
        self.crashes = crashes
        self.session = session
        self.config = config
        self.workspace = workspace
        self.aiLaunch = aiLaunch
        self.videoCompression = videoCompression
        self.toaster = toaster
        self.output = output
        self.commandLine = commandLine
    }

    // MARK: Built-in actions

    func perform(_ builtin: BuiltinAction) {
        let path = context.checkoutPath
        let branch = context.currentBranch
        switch builtin {
        case .buildRun:
            buildAndRun()
        case .buildAttach:
            buildAndAttach()
        case .build:
            buildOnly()
        case .runLastBuild:
            runLastBuild()
        case .attachLastBuild:
            attachLastBuild()
        case .openEditor:
            openInXcode(path: path)
        case .openFolder:
            openInFinder(path: path)
        case .terminal:
            openTerminal(at: path)
        case .copyBranch:
            guard let branch else { return }
            toaster.copy(branch)
        case .repository:
            openRepository()
        case .newPullRequest:
            guard let branch else { return }
            openNewPullRequest(for: branch)
        case .pullRequests:
            navigator.show(.pullRequests)
        }
    }

    // MARK: Command line

    func showCommandLine() {
        output.show(.commandLine)
        commandLine.requestFocus()
    }

    func runInCommandLine(_ command: String) {
        showCommandLine()
        guard command.trimmed.isEmpty == false else { return }
        commandLine.run(command)
    }

    // MARK: Build

    func buildAndRun() {
        navigator.show(.simulators)
        build.run()
    }

    func buildOnly() {
        navigator.show(.simulators)
        build.buildOnly()
    }

    func buildAndRun(worktreeID: Worktree.ID) {
        navigator.show(.simulators)
        build.run(worktreeID: worktreeID)
    }

    func remoteRef(for branch: String) -> String {
        BranchName(branch, remote: worktrees.gitSettings.remote).remoteRef
    }

    func buildAndRun(branch: String) {
        navigator.show(.simulators)
        build.run(branch: branch)
    }

    func buildAndRun(branch: String, on simulatorID: Simulator.ID) {
        build.selectTarget(id: simulatorID)
        buildAndRun(branch: branch)
    }

    func buildAndRun(worktreeID: Worktree.ID, on simulatorID: Simulator.ID) {
        build.selectTarget(id: simulatorID)
        buildAndRun(worktreeID: worktreeID)
    }

    func buildAndRun(on simulatorID: Simulator.ID) {
        build.run(on: simulatorID)
    }

    func buildAndAttach() {
        navigator.show(.simulators)
        build.buildAndAttach()
    }

    func runLastBuild() {
        navigator.show(.simulators)
        build.runLastBuild()
    }

    func attachLastBuild() {
        navigator.show(.simulators)
        build.attachLastBuild()
    }

    func selectBuildTarget(_ simulatorID: Simulator.ID) {
        build.selectTarget(id: simulatorID)
    }

    func pinBuildSource(worktreeID: Worktree.ID) {
        build.pin(worktreeID: worktreeID)
    }

    func useContextAsBuildSource() {
        build.useContext()
    }

    func launchInstalledApp(on simulator: Simulator, attachDebugger: Bool) {
        identity.launchInstalledApp(
            on: simulator,
            profile: build.profile(for: simulator.id),
            attachDebugger: attachDebugger,
            forceCleanInstall: build.state.cleanInstall,
            projectPath: build.sourcePath,
            fallbackAppPath: build.lastBuiltAppPath(isPhysicalDevice: simulator.isPhysical)
        )
    }

    // MARK: Logs

    func streamLogs(simulatorID: Simulator.ID) {
        navigator.show(.logs)
        logs.stream(on: simulatorID)
    }

    // MARK: Git

    func openBranchOnWeb(_ branch: String) {
        workspace.open(git.branchURL(branch))
    }

    func openNewPullRequest(for branch: String) {
        openWhenLoaded { [git] in git.newPullRequestURL(branch) }
    }

    func openNewPullRequest(for branch: String, target: String) {
        openWhenLoaded { [git] in git.newPullRequestURL(branch, target: target) }
    }

    func openRepository() {
        Task { [weak self] in
            guard let self else { return }
            workspace.open(await git.repositoryWebURL())
        }
    }

    func switchToBranch(_ branch: String) {
        guard context.isClean == false else {
            git.switchTo(branch, plan: .switchOnly)
            return
        }
        navigator.show(.git)
        toaster.show("The active checkout has local changes. Use Switch or Stash & Switch in the row of \(branch).")
    }

    func makeActive(path: String) {
        context.makeActive(path)
    }

    func openSwitchBranch() {
        navigator.openPalette(query: "Switch \(WorkContextLabelMapper.label(of: context, worktrees: worktrees).target) to ")
    }

    func showNewWorktree() {
        navigator.show(.worktrees)
        navigator.requestsNewWorktree = true
    }

    func openBranchStep(_ step: FlowStep.ID, of status: BranchStatus) {
        switch BranchPathDestinationMapper.destination(for: step, status: status) {
        case .gitChanges:
            git.section = .changes
            navigator.show(.git)
        case .git:
            navigator.show(.git)
        case .pullRequest(let iid):
            showPullRequest(iid: iid)
        case .pullRequests:
            navigator.show(.pullRequests)
        }
    }

    func createWorktree(branch: String) {
        Task { [weak self] in
            guard let self else { return }
            _ = await worktrees.createAndBootstrap(branch: branch)
        }
    }

    // MARK: GitLab

    func showPullRequests(scope: PullRequestScope) {
        pullRequests.scope = scope
        navigator.show(.pullRequests)
    }

    func open(_ target: TodayTarget) {
        switch target {
        case .pullRequests(let scope): showPullRequests(scope: scope)
        case .pullRequest(let iid): showPullRequest(iid: iid)
        case .worktrees: navigator.show(.worktrees)
        case .simulators: navigator.show(.simulators)
        case .git: navigator.show(.git)
        }
    }

    func open(_ target: ActivityTarget) {
        switch target {
        case .pullRequest(let iid): showPullRequest(iid: iid)
        case .reviewQueue: showPullRequests(scope: .reviewing)
        case .worktree: navigator.show(.worktrees)
        case .build: navigator.show(.simulators)
        case .inbox: openInbox()
        case .utilities: openUtility(.compressVideo)
        case .git: navigator.show(.git)
        case .aiSessions: navigator.show(.ai)
        }
    }

    func openUtility(_ id: UtilityID) {
        navigator.show(.utility(id))
    }

    func compressVideos(_ paths: [String]) {
        openUtility(.compressVideo)
        videoCompression.add(paths: paths)
    }

    func openNotifications() {
        navigator.show(.notifications)
    }

    func openInbox() {
        inbox.showInbox()
        navigator.show(.notifications)
    }

    func toggleWatch(iid: Int) {
        let reference = openPullRequests.words.reference(iid)
        let watching = openPullRequests.toggleWatch(iid: iid)
        toaster.show(watching ? "Watching \(reference)" : "Stopped watching \(reference)")
    }

    func setSubscribed(_ subscribed: Bool, iid: Int) {
        guard let request = pullRequests.request(id: iid) ?? openPullRequests.requests.first(where: { $0.iid == iid }) else { return }
        Task { [weak self] in
            guard let self else { return }
            guard await pullRequestSubscriptions.set(subscribed, for: request) else { return }
            let words = pullRequestSubscriptions.words
            toaster.show(subscribed ? "Subscribed to \(words.reference(iid)) on \(words.hostTitle)" : "Unsubscribed from \(words.reference(iid)) on \(words.hostTitle)")
        }
    }

    func unsubscribeFromOthers() {
        Task { [weak self] in
            guard let self else { return }
            guard let count = await pullRequestSubscriptions.unsubscribeOthers() else { return }
            let words = pullRequestSubscriptions.words
            toaster.show("Unsubscribed from \(CountText.count(count, words.request, words.requests)) on \(words.hostTitle)")
        }
    }

    func subscribeAgain() {
        Task { [weak self] in
            guard let self else { return }
            guard let count = await pullRequestSubscriptions.subscribeAgain() else { return }
            let words = pullRequestSubscriptions.words
            toaster.show("Subscribed again to \(CountText.count(count, words.request, words.requests)) on \(words.hostTitle)")
        }
    }

    func showPullRequest(iid: Int) {
        navigator.show(.pullRequests)
        Task { [weak self] in
            guard let self else { return }
            await pullRequests.reveal(iid)
        }
    }

    func startPullRequest(branch: String, origin: NewPullRequestDraft.Origin) {
        Task { [weak self] in
            guard let self else { return }
            await newPullRequest.open(branch: branch, origin: origin)
        }
    }

    func createPullRequest() {
        Task { [weak self] in
            guard let self else { return }
            guard let iid = await newPullRequest.create() else { return }
            showPullRequest(iid: iid)
        }
    }

    func fixThreads(with provider: AIProvider, _ summary: PullRequestSummary) {
        Task { [weak self] in
            guard let self else { return }
            await pullRequestDetails.load(summary.id)
            let words = pullRequests.words
            let reference = words.reference(summary.iid)
            guard let threads = pullRequestDetails.details[summary.id]?.threads else {
                aiLaunch.skip("Cannot read the threads of \(reference)", detail: pullRequestDetails.errors[summary.id] ?? "", outcome: .failure)
                return
            }
            guard threads.isEmpty == false else {
                aiLaunch.skip("\(reference) has no open threads", detail: "Nothing to fix")
                return
            }
            aiLaunch.launch(AILaunchRequestMapper.reviewThreads(summary, threads: threads, reference: reference, noun: words.request), choice: AILaunchChoice(tool: provider))
        }
    }

    func fixTests(with provider: AIProvider, worktreeID: Worktree.ID) {
        guard let run = testRuns.runs[worktreeID], run.isRunning == false, let worktree = worktrees.worktree(atPath: worktreeID) else { return }
        guard run.failures.isEmpty == false || run.issues.isEmpty == false else {
            aiLaunch.skip("Nothing to fix in \(worktree.displayName)", detail: "The last run has no failed test and no compiler error.")
            return
        }
        aiLaunch.launch(AILaunchRequestMapper.tests(run: run, worktree: worktree), choice: AILaunchChoice(tool: provider))
    }

    func fixBuild(with provider: AIProvider) {
        guard build.issues.contains(where: { $0.severity == .error }), let path = build.lastSourcePath else {
            aiLaunch.skip("Nothing to fix", detail: "The last build has no compiler error.")
            return
        }
        let branch = worktrees.worktree(atPath: path)?.branch
        aiLaunch.launch(AILaunchRequestMapper.build(scheme: build.state.scheme, checkoutPath: path, branch: branch, issues: build.issues, log: build.log), choice: AILaunchChoice(tool: provider))
    }

    func fixCrash(with provider: AIProvider, id: CrashReport.ID) {
        guard let report = crashes.crash(id) else { return }
        let path = build.lastSourcePath ?? ProjectPath(session.selectedProject.path).expanded
        aiLaunch.launch(AILaunchRequestMapper.crash(report, checkoutPath: path, branch: worktrees.worktree(atPath: path)?.branch), choice: AILaunchChoice(tool: provider))
    }

    func openCrashReport(_ id: CrashReport.ID) {
        guard let report = crashes.crash(id) else { return }
        _ = workspace.openTarget(report.path, relativeTo: "/")
    }

    // MARK: Workspace

    func openInFinder(path: String) {
        workspace.openInFinder(path: path)
    }

    func revealInFinder(path: String) {
        workspace.revealInFinder(path: path)
    }

    func openWithDefaultApp(path: String) {
        workspace.openWithDefaultApp(path: path)
    }

    func openFile(path: String) {
        workspace.openFile(path: path, line: nil)
    }

    func openFile(path: String, line: Int?) {
        workspace.openFile(path: path, line: line)
    }

    func openSourceFile(path: String, line: Int?, branch: String) {
        let root = worktrees.checkoutPath(forBranch: branch) ?? worktrees.mainCheckoutPath
        workspace.openFile(path: (root as NSString).appendingPathComponent(path), line: line)
    }

    func openInXcode(path: String) {
        workspace.openInXcode(path: path, container: config.config.xcode?.container)
    }

    func openInEditor(path: String, editor: String) {
        workspace.openInEditor(path: path, editor: editor)
    }

    func openInEditor(text: String, name: String) {
        workspace.openInEditor(text: text, name: name)
    }

    func saveText(_ text: String, suggestedName: String) {
        guard let url = FolderPicker.saveFile(suggestedName: suggestedName, prompt: "Save", message: "Choose where to save the text.") else { return }
        workspace.saveText(text, to: url.path)
    }

    func openTerminal(at path: String) {
        workspace.openTerminal(at: path)
    }

    func runInTerminal(_ command: String, at path: String, title: String) {
        workspace.runInTerminal(command, at: path, title: title)
    }

    func startAISession(_ provider: AIProvider, at path: String) {
        aiLaunch.launch(AILaunchRequestMapper.session(path: path, branch: worktrees.worktree(atPath: path)?.branch), choice: AILaunchChoice(tool: provider))
    }

    func open(_ url: URL?) {
        workspace.open(url)
    }

    // MARK: Navigation

    func openSettings() {
        navigator.show(.settings)
    }

    private func openWhenLoaded(_ url: @escaping () -> URL?) {
        guard git.snapshot == nil else {
            workspace.open(url())
            return
        }
        Task { [weak self] in
            guard let self else { return }
            await git.refresh()
            workspace.open(url())
        }
    }
}
