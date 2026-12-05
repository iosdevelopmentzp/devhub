import Foundation
import Observation
import DevHubDomain
import DevHubUI

@MainActor
@Observable
final class AILaunchStore {
    private(set) var steps: [String: AILaunchStep] = [:]
    private(set) var records: [AILaunchRecord]
    private(set) var defaults: AILaunchDefaults
    private(set) var debugCard: AILaunchRequest?

    @ObservationIgnored private let startAISession: StartAISessionUseCase
    @ObservationIgnored private let folders: any AISessionFolderRepository
    @ObservationIgnored private let configFiles: any ConfigRepository
    @ObservationIgnored private let config: ConfigStore
    @ObservationIgnored private let session: ProjectSession
    @ObservationIgnored private let settingsStore: SettingsStore
    @ObservationIgnored private let checkouts: any AILaunchCheckoutProvider
    @ObservationIgnored private let favorites: any AILaunchFavoritesLookup
    @ObservationIgnored private let activity: ActivityLog
    @ObservationIgnored private let operations: OperationLog
    @ObservationIgnored private let toaster: Toaster
    @ObservationIgnored private let workspace: WorkspaceActions
    @ObservationIgnored private let store: any KeyValueStore
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private let makeID: () -> String
    @ObservationIgnored private var tasks: [String: Task<Void, Never>] = [:]

    private static let recordsKey = "ai.launch.records"
    private static let defaultsKey = "ai.launch.defaults"

    init(
        startAISession: StartAISessionUseCase,
        folders: any AISessionFolderRepository,
        configFiles: any ConfigRepository,
        config: ConfigStore,
        session: ProjectSession,
        settings: SettingsStore,
        checkouts: any AILaunchCheckoutProvider,
        favorites: any AILaunchFavoritesLookup,
        activity: ActivityLog,
        operations: OperationLog,
        toaster: Toaster,
        workspace: WorkspaceActions,
        events: AppEvents,
        store: any KeyValueStore,
        now: @escaping () -> Date,
        makeID: @escaping () -> String
    ) {
        self.startAISession = startAISession
        self.folders = folders
        self.configFiles = configFiles
        self.config = config
        self.session = session
        self.settingsStore = settings
        self.checkouts = checkouts
        self.favorites = favorites
        self.activity = activity
        self.operations = operations
        self.toaster = toaster
        self.workspace = workspace
        self.store = store
        self.now = now
        self.makeID = makeID
        records = store.decode([AILaunchRecord].self, forKey: Self.recordsKey) ?? []
        defaults = store.decode(AILaunchDefaults.self, forKey: Self.defaultsKey) ?? AILaunchDefaults()
        events.handleAILaunchRequests { [weak self] request, choice in
            guard let self else { return }
            launch(request, choice: choice)
        }
    }

    var terminal: String {
        settingsStore.values.terminal
    }

    func settings(for touchpoint: AILaunchTouchpoint) -> AILaunchSettings {
        AILaunchSettingsPolicy.settings(for: touchpoint, layers: config.resolved.aiLayers, defaults: defaults)
    }

    func step(for request: AILaunchRequest) -> AILaunchStep? {
        steps[request.stateKey]
    }

    func isPreparing(_ request: AILaunchRequest) -> Bool {
        steps[request.stateKey] != nil
    }

    func current(for request: AILaunchRequest) -> AILaunchRecord? {
        AILaunchRecordPolicy.current(touchpoint: request.touchpoint, problemKey: request.problemKey, projectPath: session.selectedProject.path, in: records)
    }

    func earlier(for request: AILaunchRequest) -> AILaunchRecord? {
        AILaunchRecordPolicy.earlier(touchpoint: request.touchpoint, problemKey: request.problemKey, projectPath: session.selectedProject.path, in: records)
    }

    func runsIn(for checkout: AILaunchCheckout) -> AILaunchRunsIn {
        let path = resolvedPath(checkout)
        return AILaunchRunsInMapper.runsIn(checkout: checkout, resolvedPath: path, worktree: path.flatMap(checkouts.worktree(atPath:)), mainCheckoutPath: checkouts.mainCheckoutPath)
    }

    func buttonModel(for request: AILaunchRequest) -> AILaunchButtonModel? {
        AILaunchButtonMapper.model(
            request: request,
            settings: settings(for: request.touchpoint),
            step: step(for: request),
            current: current(for: request),
            earlier: earlier(for: request),
            terminal: terminal,
            runsIn: runsIn(for: request.checkout),
            checksFirst: defaults.checksFirst
        )
    }

    func cardModel(for request: AILaunchRequest, choice: AILaunchChoice) -> AILaunchCardModel {
        let settings = settings(for: request.touchpoint)
        return AILaunchCardMapper.model(
            request: request,
            settings: settings,
            choice: choice,
            terminal: terminal,
            runsIn: runsIn(for: request.checkout),
            defaultSessionName: sessionName(for: request, settings: settings)
        )
    }

    func plan(for request: AILaunchRequest, choice: AILaunchChoice) -> AILaunchPlan {
        let settings = settings(for: request.touchpoint)
        let tool = AILaunchSettingsPolicy.tool(choice: choice.tool, settings: settings)
        let ids = choice.attachmentIDs ?? Set(request.attachments.filter { settings.attach.contains($0.kind) }.map(\.id))
        let id = makeID()
        let date = now()
        return AILaunchPlan(
            request: request,
            projectPath: session.selectedProject.path,
            tool: tool,
            commandTemplate: settings.commands[tool] ?? "",
            instruction: choice.instruction ?? settings.instruction,
            context: choice.context ?? settings.context,
            attachments: request.attachments.filter { ids.contains($0.id) },
            omittedFacts: Set(request.touchpoint.attachmentKinds.filter { $0.isPartOfFacts && settings.attach.contains($0) == false }),
            remoteControl: choice.remoteControl ?? settings.remoteControl,
            sessionName: choice.sessionName ?? sessionName(for: request, settings: settings),
            sessionID: id,
            terminalApp: terminal,
            folderName: AISessionFolderPolicy.name(date: date, timeZone: .current, touchpoint: request.touchpoint, id: id),
            startedAt: date
        )
    }

    func launch(_ request: AILaunchRequest, choice: AILaunchChoice = AILaunchChoice()) {
        let key = request.stateKey
        guard steps[key] == nil else { return }
        let runsIn = runsIn(for: request.checkout)
        steps[key] = .checkout
        let plan = plan(for: request, choice: choice)
        let title = "\(AILaunchTouchpointText.launchTitle(request.touchpoint, count: request.count)) with \(AILaunchTouchpointText.toolTitle(plan.tool))"
        let operationID = runsIn.createsWorktree ? operations.start(title, at: OperationOrigin(key: "aiLaunch:" + key), retry: nil, stop: { [weak self] in self?.cancel(request) }) : nil
        tasks[key] = Task { [weak self] in
            guard let self else { return }
            await run(plan, runsIn: runsIn, operationID: operationID)
        }
    }

    func cancel(_ request: AILaunchRequest) {
        tasks[request.stateKey]?.cancel()
    }

    func resume(_ record: AILaunchRecord) {
        guard let id = record.sessionID else { return }
        workspace.runInTerminal("\(record.tool.executable) --resume \(id.shellQuoted)", at: record.checkoutPath, title: "Resumed \(AILaunchTouchpointText.toolTitle(record.tool)): \(record.sessionName)")
    }

    func copyPrompt(_ request: AILaunchRequest, choice: AILaunchChoice = AILaunchChoice()) {
        let plan = plan(for: request, choice: choice)
        Task { [weak self, startAISession] in
            let prompt = await startAISession.prompt(for: plan)
            guard let self else { return }
            toaster.copy(prompt.text, label: "the prompt of \(AILaunchTouchpointText.title(request.touchpoint).lowercased())")
        }
    }

    func factsText(for request: AILaunchRequest) async -> String {
        await Self.renderFacts(request.facts)
    }

    func useAsDefault(_ tool: AIProvider) {
        defaults.tool = tool
        saveDefaults()
    }

    func setRemoteControl(_ isOn: Bool) {
        defaults.remoteControl = isOn
        saveDefaults()
    }

    func setChecksFirst(_ isOn: Bool) {
        defaults.checksFirst = isOn
        saveDefaults()
    }

    func saveAsDefault(_ text: String, touchpoint: AILaunchTouchpoint, layer: ConfigLayer) {
        let projectPath = session.selectedProject.path
        Task { [weak self, configFiles] in
            do {
                let file = try await configFiles.writePrompt(text, key: touchpoint.rawValue, layer: layer, projectPath: projectPath)
                guard let self else { return }
                activity.log("Saved the prompt of \(AILaunchTouchpointText.title(touchpoint).lowercased())", detail: file.abbreviatingHome, outcome: .success)
                await config.reload()
            } catch {
                self?.activity.log("Could not save the prompt", detail: error.localizedDescription, outcome: .failure)
            }
        }
    }

    func customize(_ touchpoint: AILaunchTouchpoint) {
        let settings = settings(for: touchpoint)
        let projectPath = session.selectedProject.path
        Task { [weak self, configFiles] in
            do {
                let file = try await configFiles.writePrompt(settings.instruction, key: touchpoint.rawValue, layer: .user, projectPath: projectPath)
                guard let self else { return }
                workspace.openFile(path: file, line: nil)
                await config.reload()
            } catch {
                self?.activity.log("Could not write the prompt file", detail: error.localizedDescription, outcome: .failure)
            }
        }
    }

    func skip(_ title: String, detail: String, outcome: ActivityEvent.Outcome = .info) {
        activity.log(title, detail: detail, outcome: outcome)
    }

    func cleanOldSessions() async {
        let keepDays = AILaunchSettingsPolicy.keepDays(layers: config.resolved.aiLayers)
        let favoriteIDs = favorites.favoriteIDs
        let keeping = Set(records.filter { $0.sessionID.map(favoriteIDs.contains) == true }.map(\.folder))
        let date = now()
        let all = await folders.folders()
        let removed = AISessionRetentionPolicy.foldersToRemove(all, now: date, keepDays: keepDays, byteLimit: AISessionRetentionPolicy.byteLimit, keeping: keeping)
        guard removed.isEmpty == false else { return }
        await folders.remove(removed)
        activity.log("Removed \(AILaunchTouchpointText.counted(removed.count, "old AI session folder", "old AI session folders"))", detail: "Older than \(keepDays) days, or over 500 MB in all", outcome: .info)
    }

    func debugOpenCard(_ request: AILaunchRequest) {
        debugCard = request
    }

    func closeDebugCard() {
        debugCard = nil
    }

    private func run(_ plan: AILaunchPlan, runsIn: AILaunchRunsIn, operationID: OperationRecord.ID?) async {
        let request = plan.request
        let key = request.stateKey
        let checkout = request.checkout
        do {
            let result = try await startAISession.execute(
                plan,
                checkout: { [weak self] in
                    guard let self else { throw CancellationError() }
                    return try await checkoutPath(for: checkout)
                },
                onStep: { [weak self] step in
                    await self?.setStep(step, key: key, runsIn: runsIn, operationID: operationID)
                }
            )
            finish(result, plan: plan)
            operationID.map(operations.succeed)
        } catch is CancellationError {
            activity.log("Stopped: \(AILaunchTouchpointText.launchTitle(request.touchpoint, count: request.count))", detail: runsIn.sentence, outcome: .info)
            operationID.map(operations.cancel)
        } catch {
            activity.log(AILaunchTouchpointText.failureTitle(error), detail: error.localizedDescription, outcome: .failure)
            if let operationID {
                operations.fail(operationID, message: error.localizedDescription)
            }
        }
        steps[key] = nil
        tasks[key] = nil
    }

    private func setStep(_ step: AILaunchStep, key: String, runsIn: AILaunchRunsIn, operationID: OperationRecord.ID?) {
        guard steps[key] != nil else { return }
        steps[key] = step
        if let operationID {
            operations.setProgress(of: operationID, text: AILaunchButtonMapper.progress(step, runsIn: runsIn, terminal: terminal), fraction: nil)
        }
    }

    private func finish(_ result: AILaunchResult, plan: AILaunchPlan) {
        records = AILaunchRecordPolicy.appending(result.record, to: records)
        store.encode(records, forKey: Self.recordsKey)
        let request = plan.request
        let title = request.label ?? AILaunchTouchpointText.launchTitle(request.touchpoint, count: request.count)
        let place = self.runsIn(for: .path(result.record.checkoutPath)).sentence
        let attachments = AILaunchTouchpointText.counted(result.attachmentCount, "attachment", "attachments")
        activity.log("Started \(AILaunchTouchpointText.toolTitle(plan.tool)): \(title)", detail: "\(place) · \(plan.terminalApp) · \(attachments)", outcome: .info)
        if result.unknownPlaceholders.isEmpty == false {
            activity.log("Unknown placeholders in the prompt of \(request.touchpoint.rawValue)", detail: result.unknownPlaceholders.map { "{\($0)}" }.joined(separator: ", "), outcome: .failure)
        }
    }

    private func checkoutPath(for checkout: AILaunchCheckout) async throws -> String {
        switch checkout {
        case .path(let path):
            return path
        case .branch(let branch):
            if let path = checkouts.checkoutPath(forBranch: branch) {
                return path
            }
            let created = await checkouts.createAndBootstrap(branch: BranchName(branch, remote: checkouts.gitSettings.remote).remoteRef)
            try Task.checkCancellation()
            guard created, let path = checkouts.checkoutPath(forBranch: branch) else {
                throw AILaunchError.checkout("DevHub could not create a worktree for \(branch).")
            }
            return path
        }
    }

    private func resolvedPath(_ checkout: AILaunchCheckout) -> String? {
        switch checkout {
        case .path(let path): path
        case .branch(let branch): checkouts.checkoutPath(forBranch: branch)
        }
    }

    private func sessionName(for request: AILaunchRequest, settings: AILaunchSettings) -> String {
        AILaunchCommandPolicy.sessionName(
            template: settings.sessionNameTemplate,
            label: settings.label ?? request.label ?? request.touchpoint.sessionLabel,
            subject: request.subject,
            values: request.values
        )
    }

    private func saveDefaults() {
        store.encode(defaults, forKey: Self.defaultsKey)
    }

    @concurrent
    nonisolated private static func renderFacts(_ facts: AILaunchFacts) async -> String {
        AILaunchFactsPolicy.render(facts, omitting: []).text
    }
}
