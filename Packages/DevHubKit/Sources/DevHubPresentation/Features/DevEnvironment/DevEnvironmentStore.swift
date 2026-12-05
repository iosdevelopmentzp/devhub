import Foundation
import Observation
import DevHubDomain

@MainActor
@Observable
final class DevEnvironmentStore {
    private(set) var isReading = false
    private(set) var readAt: Date?
    private(set) var home = ""
    private(set) var terminalNotice: String?
    private(set) var findings: [DevEnvironmentFindingModel] = []
    private(set) var toolSections: [DevEnvironmentToolSectionModel]?
    private(set) var terminalPathRows: [DevEnvironmentPathRowModel]?
    private(set) var appPathRows: [DevEnvironmentPathRowModel]?
    private(set) var shellFileRows: [DevEnvironmentShellFileModel]?
    private(set) var homebrewState = DevEnvironmentHomebrewState.idle
    private(set) var outdatedState = DevEnvironmentOutdatedState.idle
    private(set) var homebrewModel: DevEnvironmentHomebrewModel?

    @ObservationIgnored private let repository: any DevEnvironmentRepository
    @ObservationIgnored private let activity: ActivityLog
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private var input: DevEnvironmentFindingInput?

    init(repository: any DevEnvironmentRepository, activity: ActivityLog, now: @escaping () -> Date) {
        self.repository = repository
        self.activity = activity
        self.now = now
    }

    var hasRead: Bool {
        readAt != nil
    }

    var isHomebrewLoading: Bool {
        homebrewState == .loading
    }

    // MARK: - Read

    func open() async {
        guard readAt == nil else { return }
        await refresh()
    }

    func refresh() async {
        guard isReading == false else { return }
        isReading = true
        defer { isReading = false }
        async let developerTask = repository.developerDirectory()
        let paths = await repository.paths()
        home = paths.home
        updateTerminalNotice(paths)
        let terminal = PathAuditPolicy.folders(in: paths.terminal ?? paths.app)
        let app = PathAuditPolicy.folders(in: paths.app)
        let developer = await developerTask
        input = DevEnvironmentFindingInput(shell: paths.shell, isTerminalRead: paths.terminal != nil, path: [], tools: [], developerDirectory: developer, shellFiles: [])
        async let filesTask = repository.shellFiles(for: paths.shell)
        async let toolsTask = repository.tools(DevEnvironmentToolPolicy.tools, terminalPath: terminal, developerDirectory: developer)
        let folders = await repository.folders(Array(Set((terminal + app).map(PathAuditPolicy.normalized))))
        let files = await filesTask
        input?.shellFiles = files
        shellFileRows = DevEnvironmentShellFileMapper.models(files, shell: paths.shell, home: paths.home)
        let terminalEntries = PathAuditPolicy.entries(path: paths.terminal ?? paths.app, folders: folders, files: files)
        input?.path = paths.terminal == nil ? [] : terminalEntries
        terminalPathRows = DevEnvironmentPathRowMapper.rows(terminalEntries, home: paths.home)
        appPathRows = DevEnvironmentPathRowMapper.rows(PathAuditPolicy.entries(path: paths.app, folders: folders, files: []), home: paths.home)
        let tools = await toolsTask
        input?.tools = tools
        toolSections = DevEnvironmentToolRowMapper.sections(tools: tools, developerDirectory: developer, home: paths.home)
        updateFindings()
        readAt = now()
        if homebrewState != .idle {
            await reloadHomebrew()
        }
    }

    // MARK: - Homebrew

    func loadHomebrew() async {
        guard homebrewState == .idle else { return }
        await reloadHomebrew()
    }

    func retryHomebrew() async {
        guard homebrewState != .loading else { return }
        await reloadHomebrew()
    }

    func checkOutdated() async {
        guard outdatedState != .checking, case .loaded(let homebrew) = homebrewState else { return }
        outdatedState = .checking
        do {
            let packages = try await repository.outdated()
            outdatedState = .loaded(packages)
        } catch {
            outdatedState = .failed(error.localizedDescription)
            activity.log("Cannot check Homebrew for newer versions", detail: error.localizedDescription, outcome: .failure)
        }
        homebrewModel = DevEnvironmentHomebrewMapper.model(homebrew, outdated: outdatedState.packages)
    }

    private func reloadHomebrew() async {
        homebrewState = .loading
        outdatedState = .idle
        do {
            let homebrew = try await repository.homebrew()
            homebrewState = .loaded(homebrew)
            homebrewModel = DevEnvironmentHomebrewMapper.model(homebrew, outdated: nil)
        } catch DevEnvironmentError.homebrewMissing {
            homebrewState = .failed(DevEnvironmentError.homebrewMissing.localizedDescription)
            homebrewModel = nil
        } catch {
            homebrewState = .failed(error.localizedDescription)
            homebrewModel = nil
            activity.log("Cannot read Homebrew", detail: error.localizedDescription, outcome: .failure)
        }
    }

    // MARK: - Helpers

    private func updateTerminalNotice(_ paths: DevEnvironmentPaths) {
        guard paths.terminal == nil else {
            terminalNotice = nil
            return
        }
        guard paths.shell == .zsh else {
            terminalNotice = DevEnvironmentText.terminalNotRead(shell: paths.shell)
            return
        }
        terminalNotice = DevEnvironmentText.terminalUnknown
        activity.log("Cannot read the terminal setup", detail: "zsh -l did not answer in 10 seconds", outcome: .failure)
    }

    private func updateFindings() {
        guard let input else { return }
        let models = DevEnvironmentFindingMapper.models(DevEnvironmentFindingPolicy.findings(input), entries: input.path, home: home)
        guard models != findings else { return }
        findings = models
    }
}
