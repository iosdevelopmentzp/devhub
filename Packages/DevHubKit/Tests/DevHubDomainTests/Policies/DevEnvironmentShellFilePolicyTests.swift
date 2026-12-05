import Testing
@testable import DevHubDomain

@Suite struct DevEnvironmentShellFilePolicyTests {
    private let home = "/Users/alex"

    @Test func zshReadsItsFilesInThisOrder() {
        let files = DevEnvironmentShellFilePolicy.startFiles(for: .zsh, home: home)

        #expect(files.map(\.path) == ["/etc/zshenv", "/Users/alex/.zshenv", "/etc/zprofile", "/Users/alex/.zprofile", "/etc/zshrc", "/Users/alex/.zshrc", "/etc/zlogin", "/Users/alex/.zlogin"])
        #expect(files.map(\.timing) == [.everyShell, .everyShell, .loginShell, .loginShell, .interactiveShell, .interactiveShell, .loginShellEnd, .loginShellEnd])
    }

    @Test func theFilesOfTheOtherShellAreChecked() {
        #expect(DevEnvironmentShellFilePolicy.otherShellFiles(for: .zsh, home: home) == ["/Users/alex/.bash_profile", "/Users/alex/.bash_login", "/Users/alex/.profile", "/Users/alex/.bashrc"])
        #expect(DevEnvironmentShellFilePolicy.startFiles(for: .other("fish"), home: home).isEmpty)
    }

    @Test func bashReadsOnlyTheFirstLoginFileThatExists() {
        let files = [
            file("/etc/profile", exists: true, timing: .loginShell),
            file("/Users/alex/.bash_profile", exists: false, timing: .loginShell),
            file("/Users/alex/.bash_login", exists: true, timing: .loginShell),
            file("/Users/alex/.profile", exists: true, timing: .loginShell),
        ]

        let resolved = DevEnvironmentShellFilePolicy.resolved(files, shell: .bash)

        #expect(resolved.map(\.timing) == [.loginShell, .loginShell, .loginShell, .notRead])
    }

    @Test func aFileThatAReadFileLoadsCountsAsRead() {
        let files = [
            file("/Users/alex/.zprofile", exists: true, timing: .loginShell, lines: [DevEnvironmentShellLine(number: 4, text: "source ~/.profile", kind: .source(file: "/Users/alex/.profile"))]),
            file("/Users/alex/.profile", exists: true, timing: .notRead, lines: [DevEnvironmentShellLine(number: 1, text: ". ~/.bashrc", kind: .source(file: "/Users/alex/.bashrc"))]),
            file("/Users/alex/.bashrc", exists: true, timing: .notRead),
            file("/Users/alex/.bash_login", exists: true, timing: .notRead),
        ]

        let resolved = DevEnvironmentShellFilePolicy.resolved(files, shell: .zsh)

        #expect(resolved.map(\.timing) == [.loginShell, .loadedByAnotherFile("/Users/alex/.zprofile"), .loadedByAnotherFile("/Users/alex/.profile"), .notRead])
    }

    private func file(_ path: String, exists: Bool, timing: DevEnvironmentShellFileTiming, lines: [DevEnvironmentShellLine] = []) -> DevEnvironmentShellFile {
        DevEnvironmentShellFile(path: path, exists: exists, timing: timing, lines: lines)
    }
}
