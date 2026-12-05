import Foundation
import Testing
import DevHubDomain
import DevHubUI
import DevHubTestSupport
@testable import DevHubPresentation

@Suite struct ConfigActionsStoreTests {
    private let harness = StoreHarness()

    private var store: ConfigActionsStore {
        harness.configActions
    }

    private func load(_ actions: [ResolvedAction]) async {
        harness.spies.config.loadResult = ConfigSample.resolved(actions)
        await harness.config.reload()
    }

    private func finish(_ id: String) async throws {
        try await waitUntil { store.isRunning(id) == false && store.runs[id] != nil }
    }

    @Test func aScriptRunsWithTheContextEnvironment() async throws {
        let action = ConfigSample.action("clean")
        await load([action])

        store.request(action, item: ActionItemContext(branch: "feature/ABC-1"), slot: "home.scripts:clean")
        try await finish("clean")

        let request = try #require(harness.spies.scripts.calls.first)
        #expect(request.executable == ConfigSample.directory + "/scripts/run.sh")
        #expect(request.environment["DEVHUB_BRANCH"] == "feature/ABC-1")
        #expect(request.environment["DEVHUB_PROJECT_PATH"] == ProjectSample.path)
        #expect(request.environment["DEVHUB_VERSION"] == "1.0")
        #expect(store.runs["clean"]?.status == .succeeded)
        #expect(harness.lastActivity?.outcome == .success)
        #expect(store.lastRun(of: "clean") != nil)
    }

    @Test func anAIRunStartsALaunchWithTheExpandedPrompt() async throws {
        _ = harness.aiLaunch
        let action = ConfigSample.action("triage", run: .ai("Look at {branch} and tell me what blocks it.", tool: .copilot))
        await load([action])

        store.request(action, item: ActionItemContext(branch: "feature/ABC-1"), slot: "pullRequests.row:1")
        try await finish("triage")
        try await waitUntil { harness.spies.opener.calls.count == 1 }

        guard case let .runInTerminal(_, path, command) = try #require(harness.spies.opener.calls.first) else { return }
        #expect(path == ProjectSample.path)
        #expect(command.hasPrefix("copilot --add-dir '/sessions/App/"))
        #expect(harness.spies.aiSessionFolders.writtenTexts["prompt.md"] == "Look at feature/ABC-1 and tell me what blocks it.\n")
        #expect(store.runs["triage"]?.status == .succeeded)
        try await waitUntil { harness.aiLaunch.records.first?.sessionName == "Triage · feature/ABC-1" }
    }

    @Test func aRowSimulatorGetsTheContainersOfTheApp() async throws {
        let action = ConfigSample.action("clean")
        harness.spies.launcher.containersResult = AppContainers(app: "/sim/Bundle/App.app", data: "/sim/Data/App")
        await load([action])

        store.request(action, item: ActionItemContext(simulatorUDID: "SIM-1"), slot: "network.toolbar")
        try await finish("clean")

        let request = try #require(harness.spies.scripts.calls.first)
        #expect(request.environment["DEVHUB_APP_CONTAINER"] == "/sim/Bundle/App.app")
        #expect(request.environment["DEVHUB_DATA_CONTAINER"] == "/sim/Data/App")
        #expect(request.environment["DEVHUB_PROFILE"] == "")
        #expect(harness.spies.launcher.calls.contains { if case .containers(udid: "SIM-1", bundleID: _) = $0 { true } else { false } })
    }

    @Test func aRowSimulatorGetsItsStateAndTheGroupContainers() async throws {
        harness.simulators.groups = SimulatorSample.groups
        harness.spies.launcher.containersResult = AppContainers(app: "", data: "/sim/Data/App", groups: [AppDataFile(name: "group.com.example.app", path: "/sim/Shared/A", size: 0)])
        let action = ConfigSample.action("clean")
        await load([action])

        store.request(action, item: ActionItemContext(simulatorUDID: SimulatorSample.booted.id), slot: "s")
        try await finish("clean")

        let request = try #require(harness.spies.scripts.calls.first)
        #expect(request.environment["DEVHUB_SIMULATOR_STATE"] == "booted")
        #expect(request.environment["DEVHUB_GROUP_CONTAINERS"] == "group.com.example.app\t/sim/Shared/A")
    }

    @Test func anItemBundleIDPicksTheContainersOfThatApp() async throws {
        let action = ConfigSample.action("clean")
        await load([action])

        store.request(action, item: ActionItemContext(simulatorUDID: "SIM-1", bundleID: "com.example.app.widget"), slot: "s")
        try await finish("clean")

        #expect(harness.spies.launcher.calls.contains(.containers(udid: "SIM-1", bundleID: "com.example.app.widget")))
        #expect(harness.spies.scripts.calls.first?.environment["DEVHUB_BUNDLE_ID"] == "com.example.app.widget")
    }

    @Test func itemRefreshTargetsArePostedAfterAFailure() async throws {
        harness.spies.scripts.events = [.output("boom"), .exited(1)]
        let action = ConfigSample.action("fail")
        await load([action])

        store.request(action, item: ActionItemContext(refresh: [.appData]), slot: "s")
        try await finish("fail")

        #expect(harness.postCount("refreshRequested(appData)") == 1)
    }

    @Test func theBranchFallsBackToTheMainWorktree() async throws {
        harness.spies.worktrees.listResult = .success([WorktreeSample.main])
        await harness.worktrees.refresh()
        let action = ConfigSample.action("branch")
        await load([action])

        store.request(action, item: .none, slot: "s")
        try await finish("branch")

        #expect(harness.spies.scripts.calls.first?.environment["DEVHUB_BRANCH"] == WorktreeSample.main.branch)
    }

    @Test func theCheckoutAndTheBranchComeFromTheContextWithoutTheGitTab() async throws {
        harness.spies.worktrees.listResult = .success([WorktreeSample.main, WorktreeSample.feature])
        await harness.worktrees.refresh()
        harness.workContext.makeActive(WorktreeSample.feature.path)
        let action = ConfigSample.action("branch")
        await load([action])

        store.request(action, item: .none, slot: "s")
        try await finish("branch")

        let request = try #require(harness.spies.scripts.calls.first)
        #expect(request.environment["DEVHUB_CHECKOUT_PATH"] == WorktreeSample.feature.path)
        #expect(request.environment["DEVHUB_BRANCH"] == "feature/login")
        #expect(request.environment["DEVHUB_MAIN_PATH"] == ProjectSample.path)
        #expect(request.cwd == WorktreeSample.feature.path)
        #expect(harness.spies.git.calls.contains { if case .state = $0 { true } else { false } } == false)
    }

    @Test func thePromptSaysWhichCheckoutTheActionRunsIn() async throws {
        harness.spies.worktrees.listResult = .success([WorktreeSample.main, WorktreeSample.feature])
        await harness.worktrees.refresh()
        let action = ConfigSample.action("ask", inputs: [ActionInput(key: "name", title: "Name", type: .text)])
        await load([action])
        store.request(action, item: .none, slot: "s")

        let main = store.runsIn(for: try #require(store.pending))
        harness.workContext.makeActive(WorktreeSample.feature.path)
        let worktree = store.runsIn(for: try #require(store.pending))

        #expect(main?.sentence == "⌂ dev")
        #expect(main?.isWorktree == false)
        #expect(worktree?.sentence == "worktree feature/login")
        #expect(worktree?.tint == .orange)
    }

    @Test func aCopyActionHasNoRunsInLine() async throws {
        let action = ConfigSample.action("copy", run: .copy("hello {name}", open: nil), inputs: [ActionInput(key: "name", title: "Name", type: .text)])
        await load([action])

        store.request(action, item: .none, slot: "s")

        #expect(store.runsIn(for: try #require(store.pending)) == nil)
    }

    @Test func theCleanStateOfTheContextDecidesAWhenCondition() async {
        var dirty = WorktreeSample.feature
        dirty.changedFiles = 2
        harness.spies.worktrees.listResult = .success([WorktreeSample.main, dirty])
        await harness.worktrees.refresh()
        let action = ConfigSample.action("clean-only", when: ActionCondition(git: "clean"))
        await load([action])

        let onMain = store.isVisible(.config(action))
        harness.workContext.makeActive(dirty.path)

        #expect(onMain)
        #expect(store.isVisible(.config(action)) == false)
    }

    @Test func aRowRequestByIDGetsTheRowContext() async throws {
        let action = ConfigSample.action("open", placements: [.worktreesRow])
        await load([action])

        store.request(id: "open", item: ActionItemContext(branch: "feature/ABC-2", worktreePath: "/tmp/wt", rowID: "/tmp/wt"), slot: Placement.worktreesRow.slot(for: "/tmp/wt"))
        try await finish("open")

        let environment = try #require(harness.spies.scripts.calls.first?.environment)
        #expect(environment["DEVHUB_WORKTREE_PATH"] == "/tmp/wt")
        #expect(environment["DEVHUB_ROW_ID"] == "/tmp/wt")
        #expect(environment["DEVHUB_BRANCH"] == "feature/ABC-2")
    }

    @Test func aRowRequestWithInputsOpensThePromptInTheRowSlot() async {
        let action = ConfigSample.action("ask", placements: [.gitBranchRow], confirm: "Sure?")
        await load([action])

        store.request(id: "ask", item: ActionItemContext(branch: "main", rowID: "main"), slot: Placement.gitBranchRow.slot(for: "main"))

        #expect(store.pending(in: "git.branchRow:main")?.action.id == "ask")
        #expect(store.pending(in: "git.branchRow:other") == nil)
        #expect(harness.spies.scripts.calls.isEmpty)
    }

    @Test func aRequestForAnUnknownIDShowsAToast() async {
        await load([])

        store.request(id: "gone", item: .none, slot: "s")

        #expect(harness.toaster.text?.contains("gone") == true)
        #expect(harness.spies.scripts.calls.isEmpty)
    }

    @Test func aCommandExpandsPlaceholders() async throws {
        let action = ConfigSample.action("echo", run: .command(["/bin/echo", "{branch}", "{name}"]), inputs: [ActionInput(key: "name", title: "Name", type: .text, defaultValue: "sam")])
        await load([action])

        store.runWithDefaults(action, item: ActionItemContext(branch: "main"))
        try await finish("echo")

        #expect(harness.spies.scripts.calls.first?.executable == "/bin/echo")
        #expect(harness.spies.scripts.calls.first?.arguments == ["main", "sam"])
        #expect(harness.spies.scripts.calls.first?.environment["DEVHUB_INPUT_NAME"] == "sam")
    }

    @Test func inputsAndConfirmOpenAPromptFirst() async throws {
        let action = ConfigSample.action("ask", inputs: [ActionInput(key: "target", title: "Target", type: .choice, options: [InputOption(value: "app"), InputOption(value: "widget")])], confirm: "Sure?")
        await load([action])

        store.request(action, item: .none, slot: "home.scripts:ask")

        #expect(store.pending(in: "home.scripts:ask")?.inputs == ["target": "app"])
        #expect(store.pending(in: "other") == nil)
        #expect(harness.spies.scripts.calls.isEmpty)

        store.setInput("widget", for: "target")
        store.confirmPending()
        try await finish("ask")

        #expect(store.pending == nil)
        #expect(harness.spies.scripts.calls.first?.environment["DEVHUB_INPUT_TARGET"] == "widget")
    }

    @Test func cancelPendingRunsNothing() async {
        let action = ConfigSample.action("ask", confirm: "Sure?")
        await load([action])
        store.request(action, item: .none, slot: "s")

        store.cancelPending()

        #expect(store.pending == nil)
        #expect(harness.spies.scripts.calls.isEmpty)
    }

    @Test func rememberedInputsComeBack() async throws {
        let action = ConfigSample.action("ask", inputs: [ActionInput(key: "name", title: "Name", type: .text, defaultValue: "alex", remember: true)])
        await load([action])
        store.request(action, item: .none, slot: "s")
        store.setInput("sam", for: "name")
        store.confirmPending()
        try await finish("ask")

        store.request(action, item: .none, slot: "s")

        #expect(store.pending?.inputs == ["name": "sam"])
    }

    @Test func aScriptWithoutTheExecuteBitDoesNotRun() async {
        let action = ConfigSample.action("blocked", isExecutable: false)
        await load([action])

        store.request(action, item: .none, slot: "s")

        #expect(harness.spies.scripts.calls.isEmpty)
        #expect(harness.toaster.text?.contains("chmod +x") == true)
    }

    @Test func aNonZeroExitFails() async throws {
        harness.spies.scripts.events = [.output("boom"), .exited(2)]
        let action = ConfigSample.action("fail")
        await load([action])

        store.request(action, item: .none, slot: "s")
        try await finish("fail")

        #expect(store.runs["fail"]?.failureMessage == "Exited with code 2.")
        #expect(harness.operations.latest(at: .action("fail"))?.failureMessage == "Exited with code 2.")
        #expect(harness.lastActivity?.outcome == .failure)
        #expect(harness.postCount("commandFailed") == 0)
    }

    @Test func anErrorDirectiveFailsAndOpensTheOutput() async throws {
        harness.spies.scripts.events = [.output(#"@devhub {"error": "No device"}"#), .exited(0)]
        let action = ConfigSample.action("err")
        await load([action])

        store.request(action, item: .none, slot: "s")
        try await finish("err")

        #expect(store.runs["err"]?.failureMessage == "No device")
        #expect(harness.postCount("commandFailed") == 1)
    }

    @Test func directivesDriveToastCopyProgressAndView() async throws {
        harness.spies.scripts.holdsOpen = true
        harness.spies.scripts.events = [
            .output(#"@devhub {"progress": "Step 1", "fraction": 0.5}"#),
            .output(#"@devhub {"copy": "abc"}"#),
            .output(#"@devhub {"view": {"text": "All good"}}"#),
        ]
        let action = ConfigSample.action("dir")
        await load([action])

        store.request(action, item: .none, slot: "s")

        try await waitUntil { store.runs["dir"]?.view?.text == "All good" }
        #expect(harness.operations.latest(at: .action("dir"))?.progressText == "Step 1")
        #expect(harness.operations.latest(at: .action("dir"))?.fraction == 0.5)
        #expect(harness.copied == ["abc"])
        harness.spies.scripts.finishAll()
        try await finish("dir")
        #expect(harness.operations.latest(at: .action("dir"))?.status == .succeeded)
        #expect(store.runs["dir"]?.view?.text == "All good")
    }

    @Test func aNotifyDirectivePostsANotification() async throws {
        harness.spies.scripts.events = [.output(#"@devhub {"notify": "Done", "body": "Resources ready"}"#), .exited(0)]
        let action = ConfigSample.action("note")
        await load([action])

        store.request(action, item: .none, slot: "s")
        try await finish("note")

        try await waitUntil { harness.spies.notifications.posted == [.post(title: "Done", body: "Resources ready", target: nil)] }
    }

    @Test func refreshPostsTheTargetsAfterSuccess() async throws {
        harness.spies.scripts.events = [.output(#"@devhub {"refresh": ["git"]}"#), .exited(0)]
        let action = ConfigSample.action("ref", refresh: [.worktrees])
        await load([action])

        store.request(action, item: .none, slot: "s")
        try await finish("ref")

        #expect(harness.postCount("refreshRequested(git)") == 1)
        #expect(harness.postCount("refreshRequested(worktrees)") == 1)
    }

    @Test func stopCancelsTheRun() async throws {
        harness.spies.scripts.holdsOpen = true
        let action = ConfigSample.action("long")
        await load([action])
        store.request(action, item: .none, slot: "s")
        try await waitUntil { harness.spies.scripts.calls.count == 1 }

        store.stop("long")
        try await finish("long")

        #expect(store.runs["long"]?.status == .cancelled)
        #expect(harness.operations.latest(at: .action("long"))?.status == .cancelled)
        store.dismissResult(of: "long")
        #expect(store.runs["long"] == nil)
    }

    @Test func retryOfAFailedOperationRunsTheActionAgain() async throws {
        harness.spies.scripts.events = [.output("boom"), .exited(1)]
        let action = ConfigSample.action("again")
        await load([action])
        store.request(action, item: .none, slot: "s")
        try await finish("again")
        let failed = try #require(harness.operations.latest(at: .action("again")))

        harness.operations.retry(failed.id)
        try await waitUntil { harness.spies.scripts.calls.count == 2 }
        try await finish("again")

        #expect(harness.operations.records.filter { $0.origin == .action("again") }.count == 2)
        #expect(harness.operations.record(failed.id)?.isDismissed == true)
    }

    @Test func stopOfTheOperationCancelsTheRun() async throws {
        harness.spies.scripts.holdsOpen = true
        let action = ConfigSample.action("halt")
        await load([action])
        store.request(action, item: .none, slot: "s")
        try await waitUntil { harness.spies.scripts.calls.count == 1 }
        let running = try #require(harness.operations.latest(at: .action("halt")))
        #expect(running.canStop)

        harness.operations.stop(running.id)
        try await finish("halt")

        #expect(harness.operations.record(running.id)?.status == .cancelled)
    }

    @Test func aSecondRunWhileRunningIsIgnored() async throws {
        harness.spies.scripts.holdsOpen = true
        let action = ConfigSample.action("once")
        await load([action])

        store.request(action, item: .none, slot: "s")
        store.request(action, item: .none, slot: "s")
        try await waitUntil { harness.spies.scripts.calls.isEmpty == false }

        #expect(harness.spies.scripts.calls.count == 1)
        harness.spies.scripts.finishAll()
    }

    @Test func actionsForAPlacementFollowTheConfig() async {
        await load([ConfigSample.action("pill", placements: [.gitPills]), ConfigSample.action("home")])

        #expect(store.actions(for: .gitPills).map(\.id) == ["pill"])
        #expect(store.actions(for: .homeScripts).map(\.id) == ["home"])
    }

    @Test func toolConditionsUseTheLocator() async {
        harness.spies.tools.installedTools = ["gh"]
        await load([ConfigSample.action("gh", when: ActionCondition(tool: "gh")), ConfigSample.action("glab", when: ActionCondition(tool: "glab"))])

        #expect(store.actions(for: .homeScripts).map(\.id) == ["gh"])
    }

    // MARK: Copy runs, shared tab inputs, recent values

    private let chatTab = TabConfig(id: "chat", title: "Chat", inputs: [
        ActionInput(key: "env", title: "Environment", type: .choice, options: [InputOption(value: "/qabot", title: "QA"), InputOption(value: "/prodbot", title: "PROD", confirm: "Send to PROD?")], defaultValue: "/qabot"),
        ActionInput(key: "user", title: "User ID", type: .text, recent: true),
    ], sections: [TabSection(title: "Accounts", actions: ["coins"])])

    private var coins: ResolvedAction {
        ConfigSample.action("coins", run: .copy("{env} coins {user} {amount}", open: nil), placements: [.tab("chat")], inputs: [ActionInput(key: "amount", title: "Coins", type: .number, defaultValue: "100", recent: true)])
    }

    private func loadChat() async {
        harness.spies.config.loadResult = ConfigSample.resolved([coins], tabs: [chatTab])
        await harness.config.reload()
    }

    @Test func aCopyRunRendersTheTemplateCopiesAndRecordsIt() async throws {
        await loadChat()
        store.setTabInput("4242", for: "user", tab: chatTab)
        let item = ActionItemContext(tabID: "chat", inputs: store.tabInputValues(for: chatTab))

        store.request(coins, item: item, slot: "tab.chat:0:coins")
        let pending = try #require(store.pending)
        #expect(store.copyPreview(for: pending) == "/qabot coins 4242 100")
        #expect(store.confirmation(for: pending) == nil)
        store.setInput("250", for: "amount")
        store.confirmPending()
        try await finish("coins")

        #expect(harness.copied == ["/qabot coins 4242 250"])
        #expect(store.runs["coins"]?.status == .succeeded)
        #expect(harness.spies.scripts.calls.isEmpty)
        let record = try #require(store.copyHistory(in: "chat").first)
        #expect(record.text == "/qabot coins 4242 250")
        #expect(record.actionID == "coins")
        #expect(record.title == "Coins")
        #expect(record.open == nil)
        #expect(store.copyHistory(in: nil).isEmpty)
    }

    @Test func tabInputsAreSavedPerProjectAndTab() async {
        await loadChat()

        #expect(store.tabInputValues(for: chatTab) == ["env": "/qabot", "user": ""])
        store.setTabInput("/prodbot", for: "env", tab: chatTab)

        #expect(store.tabInputValues(for: chatTab)["env"] == "/prodbot")
        #expect(harness.store.decode([String: [String: String]].self, forKey: "configActions.tabInputs")?.values.first?["env"] == "/prodbot")
    }

    @Test func aProdOptionOfTheTabAsksBeforeAnActionWithoutInputs() async throws {
        let plain = ConfigSample.action("siq", run: .copy("{env} siq {user}", open: nil), placements: [.tab("chat")])
        harness.spies.config.loadResult = ConfigSample.resolved([plain], tabs: [chatTab])
        await harness.config.reload()
        store.setTabInput("/prodbot", for: "env", tab: chatTab)
        store.setTabInput("7", for: "user", tab: chatTab)

        store.request(plain, item: ActionItemContext(tabID: "chat", inputs: store.tabInputValues(for: chatTab)), slot: "s")

        let pending = try #require(store.pending(in: "s"))
        #expect(store.confirmation(for: pending) == "Send to PROD?")
        #expect(store.copyPreview(for: pending) == "/prodbot siq 7")
        #expect(harness.copied.isEmpty)

        store.confirmPending()
        try await finish("siq")
        #expect(harness.copied == ["/prodbot siq 7"])
    }

    @Test func aQAOptionOfTheTabRunsAtOnce() async throws {
        let plain = ConfigSample.action("siq", run: .copy("{env} siq {user}", open: nil), placements: [.tab("chat")])
        harness.spies.config.loadResult = ConfigSample.resolved([plain], tabs: [chatTab])
        await harness.config.reload()
        store.setTabInput("7", for: "user", tab: chatTab)

        store.request(plain, item: ActionItemContext(tabID: "chat", inputs: store.tabInputValues(for: chatTab)), slot: "s")
        try await finish("siq")

        #expect(store.pending == nil)
        #expect(harness.copied == ["/qabot siq 7"])
    }

    @Test func recentValuesAreKeptPerScopeNewestFirstAndCanBeForgotten() async throws {
        await loadChat()
        let tabScope = store.tabScope("chat")
        let actionScope = store.actionScope("coins")
        for user in ["1", "2", "1"] {
            store.setTabInput(user, for: "user", tab: chatTab)
            store.runWithDefaults(coins, item: ActionItemContext(tabID: "chat", inputs: store.tabInputValues(for: chatTab)))
            try await finish("coins")
            store.dismissResult(of: "coins")
        }

        #expect(store.recentValues(for: "user", scope: tabScope) == ["1", "2"])
        #expect(store.recentValues(for: "amount", scope: actionScope) == ["100"])
        #expect(store.recentValues(for: "user", scope: actionScope).isEmpty)

        store.forgetRecent("2", for: "user", scope: tabScope)

        #expect(store.recentValues(for: "user", scope: tabScope) == ["1"])
        #expect(harness.store.decode([String: [String]].self, forKey: "configActions.recentInputs")?[tabScope + "|user"] == ["1"])
    }

    @Test func anEmptyRecentValueIsNotKept() async throws {
        await loadChat()

        store.runWithDefaults(coins, item: ActionItemContext(tabID: "chat", inputs: ["env": "/qabot", "user": "  "]))
        try await finish("coins")

        #expect(store.recentValues(for: "user", scope: store.tabScope("chat")).isEmpty)
    }

    @Test func resendCopiesAgainAndMovesTheRecordToTheTop() async throws {
        await loadChat()
        let first = ConfigCopyRecord(projectPath: ProjectSample.path, tabID: "chat", actionID: "coins", title: "Coins", text: "a", open: nil, date: Date(timeIntervalSince1970: 1))
        let second = ConfigCopyRecord(projectPath: ProjectSample.path, tabID: "chat", actionID: "coins", title: "Coins", text: "b", open: nil, date: Date(timeIntervalSince1970: 2))
        store.recordCopy(first)
        store.recordCopy(second)
        #expect(store.copyHistory(in: "chat").map(\.text) == ["b", "a"])

        store.resend(first)

        #expect(harness.copied == ["a"])
        #expect(store.copyHistory(in: "chat").map(\.text) == ["a", "b"])
        #expect(store.copyHistory(in: "chat").first?.date != first.date)
        #expect(harness.lastActivity?.outcome == .success)
    }

    @Test func theCopyHistoryKeepsThirtyPerProjectAndDropsDuplicates() async {
        await loadChat()
        for index in 0..<35 {
            store.recordCopy(ConfigCopyRecord(projectPath: ProjectSample.path, tabID: "chat", actionID: "coins", title: "Coins", text: "cmd \(index)", open: nil, date: Date()))
        }
        store.recordCopy(ConfigCopyRecord(projectPath: "/other", tabID: "chat", actionID: "coins", title: "Coins", text: "cmd 0", open: nil, date: Date()))
        store.recordCopy(ConfigCopyRecord(projectPath: ProjectSample.path, tabID: "chat", actionID: "coins", title: "Coins", text: "cmd 34", open: nil, date: Date()))

        let own = store.copyHistory(in: "chat")
        #expect(own.count == 30)
        #expect(own.first?.text == "cmd 34")
        #expect(own.filter { $0.text == "cmd 34" }.count == 1)
        #expect(own.contains { $0.text == "cmd 4" } == false)
        #expect(store.copyHistory.contains { $0.projectPath == "/other" })
    }

    @Test func removeAndClearDropRecordsOfTheTabOnly() async {
        await loadChat()
        let chat = ConfigCopyRecord(projectPath: ProjectSample.path, tabID: "chat", actionID: "coins", title: "Coins", text: "a", open: nil, date: Date())
        let other = ConfigCopyRecord(projectPath: ProjectSample.path, tabID: "ops", actionID: "x", title: "X", text: "b", open: nil, date: Date())
        let gone = ConfigCopyRecord(projectPath: ProjectSample.path, tabID: "chat", actionID: "coins", title: "Coins", text: "c", open: nil, date: Date())
        store.recordCopy(chat)
        store.recordCopy(other)
        store.recordCopy(gone)

        store.removeCopy(id: gone.id)
        #expect(store.copyHistory(in: "chat").map(\.text) == ["a"])

        store.clearCopyHistory(in: "chat")

        #expect(store.copyHistory(in: "chat").isEmpty)
        #expect(store.copyHistory(in: "ops").map(\.text) == ["b"])
        #expect(harness.store.decode([ConfigCopyRecord].self, forKey: "configActions.copyHistory")?.map(\.text) == ["b"])
    }

    @Test func theCopyHistoryComesBackFromTheStore() async {
        await loadChat()
        store.recordCopy(ConfigCopyRecord(projectPath: ProjectSample.path, tabID: "chat", actionID: "coins", title: "Coins", text: "saved", open: "example://chat", date: Date()))

        let again = StoreHarness(store: harness.store)

        #expect(again.configActions.copyHistory(in: "chat").first?.text == "saved")
        #expect(again.configActions.copyHistory(in: "chat").first?.open == "example://chat")
    }

    @Test func isVisibleChecksTheConditionAndKeepsBuiltins() async {
        harness.spies.tools.installedTools = ["gh"]
        let gh = ConfigSample.action("gh", when: ActionCondition(tool: "gh"))
        let glab = ConfigSample.action("glab", when: ActionCondition(tool: "glab"))
        await load([gh, glab])

        #expect(store.isVisible(.config(gh)))
        #expect(store.isVisible(.config(glab)) == false)
        #expect(store.isVisible(.builtin(.terminal)))
    }
}
