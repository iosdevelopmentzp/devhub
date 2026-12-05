import Testing
import DevHubDomain
import DevHubUI
@testable import DevHubPresentation

@MainActor
@Suite struct DevEnvironmentShellFileMapperTests {
    private let home = "/Users/alex"

    @Test func aReadFileShowsItsLinesAndWhenItIsRead() {
        let file = DevEnvironmentShellFile(path: "/Users/alex/.zprofile", exists: true, timing: .loginShell, lines: [
            DevEnvironmentShellLine(number: 3, text: "eval \"$(/opt/homebrew/bin/brew shellenv)\"", kind: .path(folders: ["/opt/homebrew/bin"])),
        ])

        let model = DevEnvironmentShellFileMapper.model(file, shell: .zsh, home: home)

        #expect(model.path == "~/.zprofile")
        #expect(model.timing == "Read when a new terminal window opens")
        #expect(model.lines == [DevEnvironmentShellLineModel(id: 3, number: "3", text: "eval \"$(/opt/homebrew/bin/brew shellenv)\"")])
        #expect(model.status == nil)
        #expect(model.canOpen)
    }

    @Test func aMissingFileCannotBeOpened() {
        let model = DevEnvironmentShellFileMapper.model(DevEnvironmentShellFile(path: "/etc/zshenv", exists: false, timing: .everyShell, lines: []), shell: .zsh, home: home)

        #expect(model.status?.text == "Not there")
        #expect(model.canOpen == false)
        #expect(model.emptyText == nil)
    }

    @Test func anUnreadFileThatChangesThePathIsMarked() {
        let line = DevEnvironmentShellLine(number: 1, text: "export PATH=$HOME/bin:$PATH", kind: .path(folders: ["/Users/alex/bin"]))
        let model = DevEnvironmentShellFileMapper.model(DevEnvironmentShellFile(path: "/Users/alex/.bash_profile", exists: true, timing: .notRead, lines: [line]), shell: .zsh, home: home)

        #expect(model.status == TagModel("Not read", tint: .orange, hint: "The shell does not read this file in a new terminal window"))
        #expect(model.timing == "Not read by zsh in a new terminal window")
    }

    @Test func aFileWithoutPathLinesSaysSo() {
        let model = DevEnvironmentShellFileMapper.model(DevEnvironmentShellFile(path: "/etc/zshrc", exists: true, timing: .interactiveShell, lines: []), shell: .zsh, home: home)

        #expect(model.emptyText == "No line here changes PATH or loads another file.")
    }

    @Test func aLoadedFileNamesItsLoader() {
        let model = DevEnvironmentShellFileMapper.model(DevEnvironmentShellFile(path: "/Users/alex/.profile", exists: true, timing: .loadedByAnotherFile("/Users/alex/.zprofile"), lines: []), shell: .zsh, home: home)

        #expect(model.timing == "Loaded by ~/.zprofile")
        #expect(DevEnvironmentShellFileModel.preview.canOpen)
    }
}
