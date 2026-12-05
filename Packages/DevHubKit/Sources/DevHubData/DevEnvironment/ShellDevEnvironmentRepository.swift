import Foundation
import DevHubDomain

struct ShellDevEnvironmentRepository: DevEnvironmentRepository {
    let shell: ShellRunner
    let loginShell: LoginShellVariables
    let scripts: any ScriptRunning
    let tools: any ToolLocating
    let files: DevEnvironmentFileReader
    let processEnvironment: [String: String]

    private static let defaultPath = "/usr/bin:/bin:/usr/sbin:/sbin"

    init(shell: ShellRunner, loginShell: LoginShellVariables, scripts: any ScriptRunning, tools: any ToolLocating, files: DevEnvironmentFileReader, processEnvironment: [String: String]) {
        self.shell = shell
        self.loginShell = loginShell
        self.scripts = scripts
        self.tools = tools
        self.files = files
        self.processEnvironment = processEnvironment
    }

    @concurrent
    func paths() async -> DevEnvironmentPaths {
        let userShell = DevEnvironmentShell(path: processEnvironment["SHELL"] ?? "/bin/zsh")
        let terminal = userShell == .zsh ? await loginShell.read(["PATH"])["PATH"] : nil
        return DevEnvironmentPaths(shell: userShell, home: files.home, terminal: terminal, app: processEnvironment["PATH"] ?? Self.defaultPath)
    }

    @concurrent
    func developerDirectory() async -> DevEnvironmentDeveloperDirectory {
        guard let result = try? await shell.run("xcode-select", ["-p"], cwd: nil), result.exitCode == 0 else { return .missing }
        return DevEnvironmentDeveloperDirectory(path: result.stdout)
    }

    @concurrent
    func folders(_ paths: [String]) async -> [String: DevEnvironmentFolder] {
        Dictionary(paths.filter { $0.isEmpty == false }.map { ($0, files.folder(at: $0)) }) { first, _ in first }
    }

    @concurrent
    func tools(_ specs: [DevEnvironmentToolSpec], terminalPath: [String], developerDirectory: DevEnvironmentDeveloperDirectory) async -> [DevEnvironmentTool] {
        let folders = DevEnvironmentToolLookup.folders(terminalPath)
        return await withTaskGroup(of: (Int, DevEnvironmentTool).self) { group in
            var results: [(Int, DevEnvironmentTool)] = []
            for (index, spec) in specs.enumerated() {
                if index >= DevEnvironmentToolPolicy.parallelRuns, let done = await group.next() {
                    results.append(done)
                }
                group.addTask {
                    (index, await tool(spec, folders: folders, developerDirectory: developerDirectory))
                }
            }
            for await done in group {
                results.append(done)
            }
            return results.sorted { $0.0 < $1.0 }.map(\.1)
        }
    }

    @concurrent
    func shellFiles(for userShell: DevEnvironmentShell) async -> [DevEnvironmentShellFile] {
        DevEnvironmentShellFileReader(files: files).read(for: userShell)
    }

    @concurrent
    func homebrew() async throws -> DevEnvironmentHomebrew {
        guard tools.path(of: "brew") != nil else { throw DevEnvironmentError.homebrewMissing }
        async let prefix = brew(HomebrewCommandPolicy.prefix)
        async let version = brew(HomebrewCommandPolicy.version)
        async let formulae = brew(HomebrewCommandPolicy.formulae)
        async let casks = brew(HomebrewCommandPolicy.casks)
        async let leaves = brew(HomebrewCommandPolicy.leaves)
        async let info = try? brew(HomebrewCommandPolicy.info)
        let summaries = HomebrewInfoParser.summaries(await info ?? "")
        let onRequest = HomebrewListParser.names(try await leaves)
        let installed = packages(try await formulae, summaries: summaries)
        return DevEnvironmentHomebrew(
            prefix: try await prefix.trimmed,
            version: DoctorPolicy.version(from: [try await version]),
            onRequest: installed.filter { onRequest.contains($0.name) },
            dependencies: installed.filter { onRequest.contains($0.name) == false },
            casks: packages(try await casks, summaries: summaries)
        )
    }

    @concurrent
    func outdated() async throws -> [DevEnvironmentOutdatedPackage] {
        guard tools.path(of: "brew") != nil else { throw DevEnvironmentError.homebrewMissing }
        return try HomebrewOutdatedParser.packages(try await brew(HomebrewCommandPolicy.outdated))
    }

    // MARK: - Tools

    private func tool(_ spec: DevEnvironmentToolSpec, folders: [String], developerDirectory: DevEnvironmentDeveloperDirectory) async -> DevEnvironmentTool {
        let copies = DevEnvironmentToolLookup.copies(of: spec.name, in: folders, files: files)
        let terminal = copies.first
        let app = tools.path(of: spec.name)
        let isSameCopy = app.map(files.resolved) == terminal.map(files.resolved)
        async let terminalVersion = version(spec, at: terminal, developerDirectory: developerDirectory)
        async let otherVersion = version(spec, at: isSameCopy ? nil : app, developerDirectory: developerDirectory)
        return DevEnvironmentTool(
            spec: spec,
            terminalCopies: copies,
            resolvedPath: terminal.map(files.resolved),
            appPath: app,
            version: await terminalVersion,
            appVersion: await otherVersion,
            isSkipped: terminal.map { DevEnvironmentToolPolicy.mayRun($0, developerDirectory: developerDirectory) == false } ?? false
        )
    }

    private func version(_ spec: DevEnvironmentToolSpec, at path: String?, developerDirectory: DevEnvironmentDeveloperDirectory) async -> String? {
        guard let path, DevEnvironmentToolPolicy.mayRun(path, developerDirectory: developerDirectory) else { return nil }
        let request = ScriptRunRequest(executable: path, arguments: spec.tool.versionArguments, cwd: nil, environment: [:], timeout: DevEnvironmentToolPolicy.versionTimeout)
        var lines: [String] = []
        do {
            for try await event in scripts.run(request) {
                if case let .output(line) = event {
                    lines.append(line)
                }
            }
        } catch {
            return nil
        }
        return DoctorPolicy.version(from: lines)
    }

    // MARK: - Homebrew

    private func packages(_ text: String, summaries: [String: String]) -> [DevEnvironmentPackage] {
        HomebrewListParser.versions(text).map { DevEnvironmentPackage(name: $0.name, version: $0.version, summary: summaries[$0.name]) }
    }

    private func brew(_ arguments: [String]) async throws -> String {
        guard HomebrewCommandPolicy.isAllowed(arguments) else {
            throw DevEnvironmentError.notAllowed((["brew"] + arguments).joined(separator: " "))
        }
        let result = try await shell.run("brew", arguments, cwd: nil, environment: HomebrewCommandPolicy.environment)
        guard result.exitCode == 0 else { throw DevEnvironmentError.command(result.failureMessage) }
        return result.stdout
    }
}
