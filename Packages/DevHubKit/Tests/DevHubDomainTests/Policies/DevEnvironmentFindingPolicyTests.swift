import Testing
@testable import DevHubDomain

@Suite struct DevEnvironmentFindingPolicyTests {
    private let xcode = DevEnvironmentDeveloperDirectory.xcode("/Applications/Xcode.app/Contents/Developer")

    @Test func aCleanSetupHasNoFinding() {
        let input = input(
            path: [entry(1, "/opt/homebrew/bin", .ok)],
            tools: [tool("gh", copies: ["/opt/homebrew/bin/gh"], app: "/opt/homebrew/bin/gh"), tool("brew", copies: ["/opt/homebrew/bin/brew"], app: "/opt/homebrew/bin/brew")]
        )

        #expect(DevEnvironmentFindingPolicy.findings(input).isEmpty)
    }

    @Test func everyBadFolderIsAFinding() {
        let input = input(path: [
            entry(1, "/usr/local/go/bin", .missing),
            entry(2, "/usr/bin", .ok),
            entry(3, "/usr/bin", .twice(firstNumber: 2)),
            entry(4, "/Users/alex/.cargo/env", .notFolder),
            entry(5, "", .empty),
        ])

        #expect(DevEnvironmentFindingPolicy.findings(input) == [
            .folderMissing(path: "/usr/local/go/bin", number: 1),
            .folderTwice(path: "/usr/bin", number: 3, firstNumber: 2),
            .folderNotFolder(path: "/Users/alex/.cargo/env", number: 4),
            .emptyEntry(number: 5),
        ])
    }

    @Test func aToolInTwoFoldersNamesTheHiddenCopies() {
        let input = input(tools: [tool("python3", copies: ["/opt/homebrew/bin/python3", "/usr/bin/python3"], app: "/opt/homebrew/bin/python3")])

        #expect(DevEnvironmentFindingPolicy.findings(input) == [.toolShadowed(name: "python3", used: "/opt/homebrew/bin/python3", hidden: ["/usr/bin/python3"])])
    }

    @Test func aToolThatOnlyTheTerminalFindsIsAFinding() {
        let input = input(tools: [tool("node", copies: ["/Users/alex/.nvm/versions/node/v22.0.0/bin/node"], app: nil)])

        #expect(DevEnvironmentFindingPolicy.findings(input) == [.toolMissingInApp(name: "node", terminalPath: "/Users/alex/.nvm/versions/node/v22.0.0/bin/node")])
    }

    @Test func withoutTheTerminalPathNoToolIsComparedWithDevHub() {
        var input = input(tools: [
            tool("node", copies: ["/Users/alex/.nvm/versions/node/v22.0.0/bin/node"], app: nil),
            tool("brew", copies: [], app: nil),
        ])
        input.isTerminalRead = false

        #expect(DevEnvironmentFindingPolicy.findings(input).isEmpty)
    }

    @Test(arguments: [
        (DevEnvironmentDeveloperDirectory.commandLineTools("/Library/Developer/CommandLineTools"), [DevEnvironmentFinding.developerDirectoryIsCommandLineTools(path: "/Library/Developer/CommandLineTools")]),
        (.missing, [.developerDirectoryMissing]),
        (.xcode("/Applications/Xcode.app/Contents/Developer"), []),
    ])
    func theSelectedDeveloperFolderMustBeAnXcode(directory: DevEnvironmentDeveloperDirectory, findings: [DevEnvironmentFinding]) {
        var input = input()
        input.developerDirectory = directory

        #expect(DevEnvironmentFindingPolicy.findings(input) == findings)
    }

    @Test func homebrewThatIsNotInstalledIsAFinding() {
        let input = input(tools: [tool("brew", copies: [], app: nil)])

        #expect(DevEnvironmentFindingPolicy.findings(input) == [.homebrewMissing])
    }

    @Test func homebrewOutsideTheTerminalPathNamesItsFolder() {
        let input = input(tools: [tool("brew", copies: [], app: "/opt/homebrew/bin/brew")])

        #expect(DevEnvironmentFindingPolicy.findings(input) == [.homebrewNotInPath(folder: "/opt/homebrew/bin")])
    }

    @Test func aShellFileThatChangesThePathButIsNotReadIsAFinding() {
        let pathLine = DevEnvironmentShellLine(number: 2, text: "export PATH=$HOME/bin:$PATH", kind: .path(folders: ["/Users/alex/bin"]))
        let sourceLine = DevEnvironmentShellLine(number: 1, text: "source ~/.aliases", kind: .source(file: "/Users/alex/.aliases"))
        let input = input(files: [
            DevEnvironmentShellFile(path: "/Users/alex/.bash_profile", exists: true, timing: .notRead, lines: [pathLine]),
            DevEnvironmentShellFile(path: "/Users/alex/.bashrc", exists: true, timing: .notRead, lines: [sourceLine]),
            DevEnvironmentShellFile(path: "/Users/alex/.profile", exists: true, timing: .loadedByAnotherFile("/Users/alex/.zprofile"), lines: [pathLine]),
            DevEnvironmentShellFile(path: "/Users/alex/.zshrc", exists: true, timing: .interactiveShell, lines: [pathLine]),
        ])

        #expect(DevEnvironmentFindingPolicy.findings(input) == [.shellFileNotRead(file: "/Users/alex/.bash_profile", shell: .zsh)])
    }

    private func input(path: [DevEnvironmentPathEntry] = [], tools: [DevEnvironmentTool] = [], files: [DevEnvironmentShellFile] = []) -> DevEnvironmentFindingInput {
        DevEnvironmentFindingInput(shell: .zsh, isTerminalRead: true, path: path, tools: tools, developerDirectory: xcode, shellFiles: files)
    }

    private func entry(_ number: Int, _ path: String, _ status: DevEnvironmentPathEntry.Status) -> DevEnvironmentPathEntry {
        DevEnvironmentPathEntry(number: number, path: path, status: status, commandCount: 1, source: nil)
    }

    private func tool(_ name: String, copies: [String], app: String?) -> DevEnvironmentTool {
        let spec = DevEnvironmentToolSpec(group: .other, tool: DoctorTool(name: name, versionArguments: ["--version"], purpose: "", installCommand: ""))
        return DevEnvironmentTool(spec: spec, terminalCopies: copies, resolvedPath: copies.first, appPath: app, version: "1.0", appVersion: nil, isSkipped: false)
    }
}
