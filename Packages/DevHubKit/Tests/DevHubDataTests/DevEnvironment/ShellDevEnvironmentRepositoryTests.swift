import Foundation
import Testing
import DevHubDomain
import DevHubTestSupport
@testable import DevHubData

@Suite struct ShellDevEnvironmentRepositoryTests {
    private let folder: TemporaryDirectory
    private let scripts = SpyScriptRunner()
    private let tools = SpyToolLocator()
    private let home = "/Users/alex"

    init() throws {
        folder = try TemporaryDirectory()
    }

    @Test func theFolderChecksTellMissingFoldersFilesAndCountCommands() async throws {
        try executable("opt/homebrew/bin/gh")
        try executable("opt/homebrew/bin/glab")
        _ = try folder.write("not a command", to: "opt/homebrew/bin/README")
        _ = try folder.write("", to: "Users/alex/.cargo/env")

        let folders = await repository().folders(["/opt/homebrew/bin", "/Users/alex/.cargo/env", "/usr/local/go/bin", ""])

        #expect(folders == [
            "/opt/homebrew/bin": DevEnvironmentFolder(path: "/opt/homebrew/bin", state: .folder, commandCount: 2),
            "/Users/alex/.cargo/env": DevEnvironmentFolder(path: "/Users/alex/.cargo/env", state: .notFolder, commandCount: 0),
            "/usr/local/go/bin": DevEnvironmentFolder(path: "/usr/local/go/bin", state: .missing, commandCount: 0),
        ])
    }

    @Test func aToolIsFoundInEveryFolderAndTheFirstCopyIsRead() async throws {
        try executable("opt/homebrew/bin/python3")
        try executable("usr/bin/python3")
        try FileManager.default.createDirectory(atPath: folder.path("usr/local"), withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(atPath: folder.path("usr/local/bin"), withDestinationPath: folder.path("opt/homebrew/bin"))
        tools.installedTools = ["python3"]
        scripts.events = [.output("Python 3.13.7"), .exited(0)]
        let spec = try #require(DevEnvironmentToolPolicy.tools.first { $0.name == "python3" })

        let found = await repository().tools([spec], terminalPath: ["/opt/homebrew/bin", "/usr/local/bin", "/usr/bin", "/opt/homebrew/bin/"], developerDirectory: .xcode("/Applications/Xcode.app/Contents/Developer"))

        #expect(found.map(\.terminalCopies) == [["/opt/homebrew/bin/python3", "/usr/bin/python3"]])
        #expect(found.map(\.version) == ["3.13.7"])
        #expect(found.map(\.appPath) == ["/usr/local/bin/python3"])
        #expect(scripts.calls.map(\.executable) == ["/opt/homebrew/bin/python3"])
        #expect(scripts.calls.allSatisfy { $0.arguments == ["--version"] && $0.timeout == .seconds(5) })
    }

    @Test func aStarterOfTheDeveloperToolsIsNotRunWithoutXcode() async throws {
        try executable("usr/bin/git")
        let spec = try #require(DevEnvironmentToolPolicy.tools.first { $0.name == "git" })

        let found = await repository().tools([spec], terminalPath: ["/usr/bin"], developerDirectory: .missing)

        #expect(found.map(\.isSkipped) == [true])
        #expect(found.map(\.version) == [nil])
        #expect(scripts.calls.isEmpty)
    }

    @Test func theShellFilesKeepOnlyThePathLinesAndKnowWhatIsRead() async throws {
        _ = try folder.write(HomebrewFixture.zprofile, to: "Users/alex/.zprofile")
        _ = try folder.write("export PATH=$HOME/old/bin:$PATH\n", to: "Users/alex/.bash_profile")
        _ = try folder.write("/usr/local/bin\n/usr/bin\n", to: "etc/paths")
        _ = try folder.write("/Library/Apple/usr/bin\n", to: "etc/paths.d/10-example")

        let files = await repository().shellFiles(for: .zsh)

        #expect(files.map(\.path) == [
            "/etc/zshenv", "/Users/alex/.zshenv", "/etc/zprofile", "/Users/alex/.zprofile", "/etc/zshrc", "/Users/alex/.zshrc", "/etc/zlogin", "/Users/alex/.zlogin",
            "/etc/paths", "/etc/paths.d/10-example", "/Users/alex/.bash_profile",
        ])
        #expect(files.filter(\.exists).map(\.path) == ["/Users/alex/.zprofile", "/etc/paths", "/etc/paths.d/10-example", "/Users/alex/.bash_profile"])
        #expect(files[3].lines.count == 8)
        #expect(files[3].lines.allSatisfy { $0.text.contains("ghp_") == false })
        #expect(files[9].lines.map(\.kind) == [.path(folders: ["/Library/Apple/usr/bin"])])
        #expect(files[10].timing == .notRead)
    }

    @Test func theTerminalPathIsNotReadForAnotherShell() async {
        let paths = await repository(environment: ["SHELL": "/opt/homebrew/bin/fish", "PATH": "/usr/bin:/bin"]).paths()

        #expect(paths == DevEnvironmentPaths(shell: .other("fish"), home: home, terminal: nil, app: "/usr/bin:/bin"))
    }

    @Test func homebrewIsNotCalledWhenItIsNotInstalled() async {
        await #expect(throws: DevEnvironmentError.homebrewMissing) {
            try await repository().homebrew()
        }
        await #expect(throws: DevEnvironmentError.homebrewMissing) {
            try await repository().outdated()
        }
    }

    private func repository(environment: [String: String] = ["SHELL": "/bin/zsh"]) -> ShellDevEnvironmentRepository {
        let shell = ShellRunner(recorder: SpyCommandRecorder())
        return ShellDevEnvironmentRepository(
            shell: shell,
            loginShell: LoginShellVariables(shell: shell, environment: [:], timeout: .seconds(10)),
            scripts: scripts,
            tools: RootedToolLocator(root: folder.url.path, tools: tools),
            files: DevEnvironmentFileReader(root: folder.url.path, home: home),
            processEnvironment: environment
        )
    }

    private func executable(_ path: String) throws {
        let file = try folder.write("#!/bin/sh\n", to: path)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: file.path)
    }
}

private struct RootedToolLocator: ToolLocating {
    let root: String
    let tools: SpyToolLocator

    func isInstalled(_ executable: String) -> Bool {
        tools.isInstalled(executable)
    }

    func path(of executable: String) -> String? {
        tools.isInstalled(executable) ? "/usr/local/bin/" + executable : nil
    }

    func fileExists(atPath path: String) -> Bool {
        FileManager.default.fileExists(atPath: root + path)
    }
}
