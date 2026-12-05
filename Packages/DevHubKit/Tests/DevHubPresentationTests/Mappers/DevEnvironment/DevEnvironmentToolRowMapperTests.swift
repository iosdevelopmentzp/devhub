import Testing
import DevHubDomain
import DevHubUI
@testable import DevHubPresentation

@MainActor
@Suite struct DevEnvironmentToolRowMapperTests {
    private let home = "/Users/alex"

    @Test func aFoundToolShowsItsVersionOriginAndPath() {
        let row = DevEnvironmentToolRowMapper.row(for: tool("node", copies: ["/opt/homebrew/bin/node"], resolved: "/opt/homebrew/Cellar/node/24.8.0/bin/node", app: "/opt/homebrew/bin/node", version: "24.8.0"), home: home)

        #expect(row.version == "24.8.0")
        #expect(row.origin?.text == "Homebrew")
        #expect(row.path == "/opt/homebrew/bin/node")
        #expect(row.notes.isEmpty)
        #expect(row.isMissing == false)
    }

    @Test func theOriginComesFromTheRealFileAndThePathFromTheHome() {
        let row = DevEnvironmentToolRowMapper.row(for: tool("claude", copies: ["/Users/alex/.local/bin/claude"], resolved: "/Users/alex/.nvm/versions/node/v22.0.0/lib/node_modules/x/cli.js", app: "/Users/alex/.local/bin/claude", version: "2.1.0"), home: home)

        #expect(row.origin?.text == "nvm")
        #expect(row.path == "~/.local/bin/claude")
    }

    @Test func aMissingToolSaysSo() {
        let row = DevEnvironmentToolRowMapper.row(for: tool("pod", copies: [], resolved: nil, app: nil, version: nil), home: home)

        #expect(row.version == "Not installed")
        #expect(row.isMissing)
        #expect(row.fullPath == nil)
        #expect(row.notes.isEmpty)
    }

    @Test func theNotesTellHiddenCopiesAndTheCopyOfDevHub() {
        var python = tool("python3", copies: ["/opt/homebrew/bin/python3", "/usr/bin/python3"], resolved: nil, app: "/usr/bin/python3", version: "3.13.7")
        python.appVersion = "3.9.6"

        let row = DevEnvironmentToolRowMapper.row(for: python, home: home)

        #expect(row.notes == ["1 more copy is hidden behind it: /usr/bin/python3", "DevHub uses /usr/bin/python3, version 3.9.6"])
    }

    @Test func aToolThatDevHubDoesNotFindHasANote() {
        let row = DevEnvironmentToolRowMapper.row(for: tool("node", copies: ["/Users/alex/.nvm/bin/node"], resolved: nil, app: nil, version: "22.0.0"), home: home)

        #expect(row.notes == ["DevHub does not find it"])
    }

    @Test func aSkippedStarterIsNotRun() {
        var git = tool("git", copies: ["/usr/bin/git"], resolved: nil, app: "/usr/bin/git", version: nil)
        git.isSkipped = true

        let row = DevEnvironmentToolRowMapper.row(for: git, home: home)

        #expect(row.version == "Not run")
        #expect(row.notes.first?.hasPrefix("Not run:") == true)
    }

    @Test(arguments: [
        (DevEnvironmentDeveloperDirectory.xcode("/Applications/Xcode.app/Contents/Developer"), Optional("Xcode"), false),
        (.commandLineTools("/Library/Developer/CommandLineTools"), "Command Line Tools", false),
        (.missing, nil, true),
    ])
    func theAppleGroupStartsWithTheSelectedDeveloperFolder(directory: DevEnvironmentDeveloperDirectory, origin: String?, isMissing: Bool) {
        let sections = DevEnvironmentToolRowMapper.sections(tools: [tool("swift", copies: ["/usr/bin/swift"], resolved: nil, app: "/usr/bin/swift", version: "6.3", group: .apple)], developerDirectory: directory, home: home)

        #expect(sections.map(\.title) == ["Apple"])
        #expect(sections.first?.rows.map(\.name) == ["xcode-select -p", "swift"])
        #expect(sections.first?.rows.first?.origin?.text == origin)
        #expect(sections.first?.rows.first?.isMissing == isMissing)
    }

    @Test func emptyGroupsAreLeftOut() {
        let sections = DevEnvironmentToolRowMapper.sections(tools: [tool("gh", copies: [], resolved: nil, app: nil, version: nil, group: .codeHostsAndAI)], developerDirectory: nil, home: home)

        #expect(sections.map(\.id) == [.codeHostsAndAI])
        #expect(DevEnvironmentToolRowModel.preview.notes.count == 1)
    }

    private func tool(_ name: String, copies: [String], resolved: String?, app: String?, version: String?, group: DevEnvironmentToolGroup = .languages) -> DevEnvironmentTool {
        let spec = DevEnvironmentToolSpec(group: group, tool: DoctorTool(name: name, versionArguments: ["--version"], purpose: "", installCommand: ""))
        return DevEnvironmentTool(spec: spec, terminalCopies: copies, resolvedPath: resolved, appPath: app, version: version, appVersion: nil, isSkipped: false)
    }
}
