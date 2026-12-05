import Testing
import DevHubDomain
import DevHubUI
@testable import DevHubPresentation

@MainActor
@Suite struct DevEnvironmentFindingMapperTests {
    private let home = "/Users/alex"

    @Test func aMissingFolderNamesTheLineThatAddsIt() {
        let entries = [DevEnvironmentPathEntry(number: 4, path: "/usr/local/go/bin", status: .missing, commandCount: 0, source: DevEnvironmentPathSource(file: "/Users/alex/.zshrc", line: 12))]

        let model = DevEnvironmentFindingMapper.model(.folderMissing(path: "/usr/local/go/bin", number: 4), id: "0", entries: entries, home: home)

        #expect(model.title == "The PATH folder /usr/local/go/bin does not exist")
        #expect(model.action == "Remove it from ~/.zshrc, line 12.")
        #expect(model.command == nil)
        #expect(model.tint == .orange)
    }

    @Test func aHiddenCopyIsOnlyANote() {
        let model = DevEnvironmentFindingMapper.model(.toolShadowed(name: "python3", used: "/opt/homebrew/bin/python3", hidden: ["/usr/bin/python3"]), id: "0", entries: [], home: home)

        #expect(model.title == "python3 is installed 2 times")
        #expect(model.reason == "The terminal uses /opt/homebrew/bin/python3. Hidden behind it: /usr/bin/python3.")
        #expect(model.tint == .blue)
    }

    @Test(arguments: [
        (DevEnvironmentFinding.toolMissingInApp(name: "node", terminalPath: "/Users/alex/.nvm/versions/node/v22.0.0/bin/node"), "mkdir -p ~/.local/bin && ln -sf \"/Users/alex/.nvm/versions/node/v22.0.0/bin/node\" ~/.local/bin/node"),
        (.developerDirectoryIsCommandLineTools(path: "/Library/Developer/CommandLineTools"), "sudo xcode-select -s /Applications/Xcode.app"),
        (.developerDirectoryMissing, "xcode-select --install"),
        (.homebrewNotInPath(folder: "/opt/homebrew/bin"), "eval \"$(/opt/homebrew/bin/brew shellenv)\""),
    ])
    func aFindingWithAFixGivesACommandToCopy(finding: DevEnvironmentFinding, command: String) {
        #expect(DevEnvironmentFindingMapper.model(finding, id: "0", entries: [], home: home).command == command)
    }

    @Test(arguments: [
        DevEnvironmentFinding.folderTwice(path: "/usr/bin", number: 3, firstNumber: 1),
        .folderNotFolder(path: "/Users/alex/.cargo/env", number: 2),
        .emptyEntry(number: 5),
        .homebrewMissing,
        .shellFileNotRead(file: "/Users/alex/.bash_profile", shell: .zsh),
    ])
    func aFindingWithoutASafeCommandSaysWhatToDo(finding: DevEnvironmentFinding) {
        let model = DevEnvironmentFindingMapper.model(finding, id: "0", entries: [], home: home)

        #expect(model.command == nil)
        #expect(model.title.isEmpty == false)
        #expect(model.reason.isEmpty == false)
        #expect(model.action.isEmpty == false)
    }

    @Test func aFileOfTheOtherShellIsShownFromTheHome() {
        let model = DevEnvironmentFindingMapper.model(.shellFileNotRead(file: "/Users/alex/.bash_profile", shell: .zsh), id: "0", entries: [], home: home)

        #expect(model.title == "~/.bash_profile changes PATH, but zsh does not read it")
        #expect(model.action == "Move the PATH lines into ~/.zprofile.")
    }

    @Test func eachModelGetsItsPlaceAsID() {
        let models = DevEnvironmentFindingMapper.models([.homebrewMissing, .developerDirectoryMissing], entries: [], home: home)

        #expect(models.map(\.id) == ["0", "1"])
        #expect(DevEnvironmentFindingModel.preview.command != nil)
    }
}
