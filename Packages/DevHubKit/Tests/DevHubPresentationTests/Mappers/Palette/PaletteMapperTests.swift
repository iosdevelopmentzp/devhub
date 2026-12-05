import DevHubDomain
import Testing
@testable import DevHubPresentation

@Suite struct PaletteMapperTests {
    private let clean = ConfigSample.action("clean")

    private var sources: PaletteSources {
        PaletteSources(
            tabs: [TabItem(id: .feature(.git), title: "Git", systemImage: "arrow.triangle.pull", searchPrompt: nil)],
            actions: [.builtin(.terminal), .config(clean)],
            simulators: [SimulatorFixture.iPhone],
            targetID: nil,
            branches: ["main", "feature/ABC-123-login"],
            currentBranch: "main",
            activePath: WorktreeFixture.mainPath,
            contextTarget: "main checkout",
            worktrees: [WorktreeFixture.main, WorktreeFixture.linked],
            pullRequests: [PullRequestSummaryFixture.open],
            sessions: [AISessionFixture.session],
            favoriteSessionIDs: [],
            isKeepAwakeOn: false,
            keepsDisplayOn: false,
            projects: [ProjectSample.app, ProjectSample.other],
            selectedProjectID: ProjectSample.app.id,
            requestNumber: CodeHostWords.gitHub.reference
        )
    }

    private var items: [PaletteItem] {
        PaletteMapper.items(from: sources) { $0.id }
    }

    @Test func everySourceGivesItsCommands() {
        let commands = items.map(\.command)

        #expect(commands.contains(.showTab(.feature(.git))))
        #expect(commands.contains(.runAction(.builtin(.terminal))))
        #expect(commands.contains(.runAction(.config(clean))))
        #expect(commands.contains(.buildAndRun(on: SimulatorFixture.iPhone.id)))
        #expect(commands.contains(.selectTarget(SimulatorFixture.iPhone.id)))
        #expect(commands.contains(.switchBranch("feature/ABC-123-login")))
        #expect(commands.contains(.buildBranch("feature/ABC-123-login")))
        #expect(commands.contains(.createWorktree("feature/ABC-123-login")))
        #expect(commands.contains(.buildWorktree(WorktreeFixture.linked.id)))
        #expect(commands.contains(.openFolder(WorktreeFixture.linked.path)))
        #expect(commands.contains(.showPullRequest(PullRequestSummaryFixture.open.iid)))
        #expect(commands.contains(.resumeSession(command: AISessionFixture.session.terminalCommand, folder: AISessionFixture.session.cwd, title: "Resumed Claude session")))
        #expect(commands.contains(.startSession(provider: .claude, folder: WorktreeFixture.mainPath)))
        #expect(commands.contains(.startSession(provider: .copilot, folder: WorktreeFixture.mainPath)))
        #expect(commands.contains(.makeActive(WorktreeFixture.linked.path)))
        #expect(commands.last == .openSettings)
    }

    @Test func aNewSessionItemNamesTheToolAndTheActiveCheckout() throws {
        let item = try #require(items.first { $0.command == .startSession(provider: .claude, folder: WorktreeFixture.mainPath) })

        #expect(item.title == "Start Claude Code in the main checkout")
        #expect(item.section == "AI sessions")
        #expect(item.systemImage == "plus.bubble")
    }

    @Test func theCurrentBranchTheMainWorktreeAndTheTargetAreLeftOut() {
        var withTarget = sources
        withTarget.targetID = SimulatorFixture.iPhone.id
        let commands = PaletteMapper.items(from: withTarget) { $0.id }.map(\.command)

        #expect(commands.contains(.switchBranch("main")) == false)
        #expect(commands.contains(.openFolder(WorktreeFixture.main.path)) == false)
        #expect(commands.contains(.selectTarget(SimulatorFixture.iPhone.id)) == false)
    }

    @Test func branchCommandsNameTheActiveCheckout() throws {
        var inWorktree = sources
        inWorktree.activePath = WorktreeFixture.linked.path
        inWorktree.contextTarget = "worktree feature/login"
        inWorktree.currentBranch = "feature/login"
        let found = PaletteMapper.items(from: inWorktree) { $0.id }

        let main = try #require(items.first { $0.command == .switchBranch("feature/ABC-123-login") })
        let worktree = try #require(found.first { $0.command == .switchBranch("feature/ABC-123-login") })

        #expect(main.title == "Switch main checkout to feature/ABC-123-login")
        #expect(worktree.title == "Switch worktree feature/login to feature/ABC-123-login")
        #expect(found.first { $0.command == .makeActive(WorktreeFixture.mainPath) }?.title == "Make main checkout active")
        #expect(found.contains { $0.command == .makeActive(WorktreeFixture.linked.path) } == false)
    }

    @Test func aBranchWithAWorktreeIsMadeActiveNotSwitched() {
        var withWorktreeBranch = sources
        withWorktreeBranch.branches = ["main", "feature/login"]
        let commands = PaletteMapper.items(from: withWorktreeBranch) { $0.id }.map(\.command)

        #expect(commands.contains(.switchBranch("feature/login")) == false)
        #expect(commands.contains(.createWorktree("feature/login")) == false)
        #expect(commands.contains(.buildBranch("feature/login")))
        #expect(commands.contains(.makeActive(WorktreeFixture.linked.path)))
    }

    @Test func aRequestTitleUsesTheHostReference() {
        #expect(items.contains { $0.title.hasPrefix("#\(PullRequestSummaryFixture.open.iid) ") })
    }

    @Test func everyWordMustMatchAndTitlePrefixesComeFirst() {
        let found = PaletteMapper.matches(items, query: "ABC-123 build")

        #expect(found.map(\.command) == [.buildBranch("feature/ABC-123-login")])
        #expect(PaletteMapper.matches(items, query: "git").first?.command == .showTab(.feature(.git)))
        #expect(PaletteMapper.matches(items, query: "nothing like this").isEmpty)
        #expect(PaletteMapper.matches(items, query: " ").count == min(items.count, PaletteMapper.limit))
    }

    @Test func keepAwakeItemNamesTheNextState() {
        var awake = sources
        awake.isKeepAwakeOn = true

        #expect(items.first { $0.command == .toggleKeepAwake }?.title == "Keep Mac awake")
        #expect(PaletteMapper.items(from: awake) { $0.id }.first { $0.command == .toggleKeepAwake }?.title == "Let the Mac sleep")
    }

    @Test func keepDisplayOnItemNamesTheNextState() {
        var displayOn = sources
        displayOn.keepsDisplayOn = true

        #expect(items.first { $0.command == .toggleKeepDisplayOn }?.title == "Keep Display On")
        #expect(PaletteMapper.items(from: displayOn) { $0.id }.first { $0.command == .toggleKeepDisplayOn }?.title == "Let the Display Sleep")
    }

    @Test func favoriteSessionsComeFirstWithAStar() {
        let second = AISessionSample.session(id: "favorite", cwd: AISessionFixture.session.cwd)
        var favored = sources
        favored.sessions = [AISessionFixture.session, second]
        favored.favoriteSessionIDs = ["favorite"]

        let sessions = PaletteMapper.items(from: favored) { $0.id }.filter { $0.id.hasPrefix("session:") }

        #expect(sessions.map(\.id) == ["session:favorite", "session:\(AISessionFixture.session.id)"])
        #expect(sessions.first?.systemImage == "star.fill")
        #expect(sessions.first?.subtitle.hasPrefix("Favorite · ") == true)
    }

    @Test func otherProjectsCanBeSelectedWithTheirShortcut() {
        let projects = items.filter { $0.section == "Projects" }

        #expect(projects.map(\.command) == [.selectProject(ProjectSample.other.id)])
        #expect(projects.first?.title == "Switch to project \(ProjectSample.other.name)")
        #expect(projects.first?.subtitle.hasPrefix("⌃⌘2") == true)
    }

    @Test func aDeviceSaysWhetherItIsConnected() {
        var sources = sources
        sources.simulators = [SimulatorFixture.device, SimulatorFixture.offlineDevice]

        let subtitles = PaletteMapper.items(from: sources) { $0.id }.filter { $0.section == "Simulators" }.map(\.subtitle)

        #expect(subtitles.contains("connected device"))
        #expect(subtitles.contains("device, not connected"))
    }

    // MARK: Groups

    @Test func anEmptyQueryGroupsTheItemsInTheirFirstOrder() {
        let groups = PaletteMapper.groups(for: items, query: "", recents: PaletteRecents())

        #expect(groups.map(\.title) == ["Tabs", "Projects", "Actions", "Simulators", "Branches", "Worktrees", "Pull requests", "AI sessions"])
        #expect(groups.flatMap(\.items).count == min(items.count, PaletteMapper.limit))
    }

    @Test func recentPicksComeFirstAndLeaveTheirGroup() {
        let recents = PaletteRecents().adding("tab:git").adding("keepAwake").adding("gone")

        let groups = PaletteMapper.groups(for: items, query: "", recents: recents)

        #expect(groups.first == PaletteGroup(title: "Recent", items: items.filter { $0.id == "keepAwake" } + items.filter { $0.id == "tab:git" }))
        #expect(groups.dropFirst().flatMap(\.items).contains { $0.id == "tab:git" || $0.id == "keepAwake" } == false)
        #expect(groups.dropFirst().map(\.title) == ["Projects", "Actions", "Simulators", "Branches", "Worktrees", "Pull requests", "AI sessions", "Tabs"])
    }

    @Test func aQueryHidesTheRecentGroup() {
        let recents = PaletteRecents().adding("tab:git")

        let groups = PaletteMapper.groups(for: items, query: "git", recents: recents)

        #expect(groups.contains { $0.title == PaletteGroup.recentTitle } == false)
        #expect(groups.first?.title == "Tabs")
    }

    @Test func groupsOfAQueryFollowTheirBestMatch() {
        let groups = PaletteMapper.groups(for: items, query: "ABC-123", recents: PaletteRecents())

        #expect(groups.map(\.title) == ["Branches"])
        #expect(groups.first?.items.map(\.command) == [.switchBranch("feature/ABC-123-login"), .buildBranch("feature/ABC-123-login"), .createWorktree("feature/ABC-123-login")])
    }

    @Test func groupsKeepTheOrderInWhichTheirSectionsFirstAppear() {
        let groups = PaletteMapper.grouped([
            PaletteItem(id: "a", title: "Run Last Build", subtitle: "", systemImage: "bolt", section: "Actions", command: .openSettings),
            PaletteItem(id: "b", title: "Build & Run on iPhone", subtitle: "", systemImage: "play", section: "Simulators", command: .openSettings),
            PaletteItem(id: "c", title: "Build", subtitle: "", systemImage: "bolt", section: "Actions", command: .openSettings)
        ])

        #expect(groups.map(\.title) == ["Actions", "Simulators"])
        #expect(groups.first?.items.map(\.id) == ["a", "c"])
    }

    @Test func theCommandLineIsAGroupOfItsOwn() throws {
        let group = try #require(PaletteMapper.commandLineGroup(query: "> git log", folder: "/repo"))

        #expect(group.title == "Command line")
        #expect(group.items.map(\.command) == [.runInCommandLine("git log")])
        #expect(PaletteMapper.commandLineGroup(query: "git log", folder: "/repo") == nil)
    }

    // MARK: Command line

    @Test func aQueryWithAnArrowRunsInTheCommandLine() throws {
        let item = try #require(PaletteMapper.commandLineItem(query: "> git reflog -5", folder: "/repo"))

        #expect(item.title == "Run git reflog -5")
        #expect(item.subtitle == "In the command line, in /repo")
        #expect(item.command == .runInCommandLine("git reflog -5"))
    }

    @Test func anArrowAloneAsksForACommand() throws {
        let item = try #require(PaletteMapper.commandLineItem(query: ">", folder: "/repo"))

        #expect(item.title == "Type a command after >")
        #expect(item.command == .runInCommandLine(""))
    }

    @Test func aQueryWithoutAnArrowIsNotACommand() {
        #expect(PaletteMapper.commandLineItem(query: "git", folder: "/repo") == nil)
    }
}
