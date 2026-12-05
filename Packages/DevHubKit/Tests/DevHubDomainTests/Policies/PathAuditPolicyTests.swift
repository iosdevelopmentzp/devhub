import Testing
@testable import DevHubDomain

@Suite struct PathAuditPolicyTests {
    private let folders: [String: DevEnvironmentFolder] = [
        "/opt/homebrew/bin": DevEnvironmentFolder(path: "/opt/homebrew/bin", state: .folder, commandCount: 120),
        "/usr/bin": DevEnvironmentFolder(path: "/usr/bin", state: .folder, commandCount: 900),
        "/usr/local/go/bin": DevEnvironmentFolder(path: "/usr/local/go/bin", state: .missing, commandCount: 0),
        "/Users/alex/.cargo/env": DevEnvironmentFolder(path: "/Users/alex/.cargo/env", state: .notFolder, commandCount: 0),
    ]

    @Test func theEntriesKeepTheOrderAndTheEmptyEntries() {
        #expect(PathAuditPolicy.folders(in: "/a::/b:") == ["/a", "", "/b", ""])
    }

    @Test(arguments: [
        ("/opt/homebrew/bin", DevEnvironmentPathEntry.Status.ok),
        ("/usr/local/go/bin", .missing),
        ("/Users/alex/.cargo/env", .notFolder),
        ("/nowhere", .missing),
    ])
    func aFolderGetsTheStatusOfItsCheck(folder: String, status: DevEnvironmentPathEntry.Status) {
        let entries = PathAuditPolicy.entries(path: folder, folders: folders, files: [])

        #expect(entries.map(\.status) == [status])
    }

    @Test func aFolderThatComesAgainPointsAtItsFirstPlace() {
        let entries = PathAuditPolicy.entries(path: "/usr/bin:/opt/homebrew/bin:/usr/bin/", folders: folders, files: [])

        #expect(entries.map(\.status) == [.ok, .ok, .twice(firstNumber: 1)])
        #expect(entries.map(\.number) == [1, 2, 3])
        #expect(entries.map(\.path) == ["/usr/bin", "/opt/homebrew/bin", "/usr/bin"])
        #expect(entries.map(\.commandCount) == [900, 120, 900])
    }

    @Test func anEmptyEntryMeansTheCurrentFolder() {
        let entries = PathAuditPolicy.entries(path: "/usr/bin::/opt/homebrew/bin", folders: folders, files: [])

        #expect(entries.map(\.status) == [.ok, .empty, .ok])
    }

    @Test func theSourceIsTheFirstReadFileThatNamesTheFolder() {
        let unread = DevEnvironmentShellFile(path: "/Users/alex/.bash_profile", exists: true, timing: .notRead, lines: [
            DevEnvironmentShellLine(number: 1, text: "export PATH=/opt/homebrew/bin:$PATH", kind: .path(folders: ["/opt/homebrew/bin"])),
        ])
        let profile = DevEnvironmentShellFile(path: "/Users/alex/.zprofile", exists: true, timing: .loginShell, lines: [
            DevEnvironmentShellLine(number: 1, text: "source ~/.aliases", kind: .source(file: "/Users/alex/.aliases")),
            DevEnvironmentShellLine(number: 3, text: "eval \"$(/opt/homebrew/bin/brew shellenv)\"", kind: .path(folders: ["/opt/homebrew/bin/", "/opt/homebrew/sbin"])),
        ])
        let paths = DevEnvironmentShellFile(path: "/etc/paths", exists: true, timing: .pathList, lines: [
            DevEnvironmentShellLine(number: 2, text: "/usr/bin", kind: .path(folders: ["/usr/bin"])),
        ])

        let entries = PathAuditPolicy.entries(path: "/opt/homebrew/bin:/usr/bin:/usr/local/go/bin", folders: folders, files: [unread, profile, paths])

        #expect(entries.map(\.source) == [
            DevEnvironmentPathSource(file: "/Users/alex/.zprofile", line: 3),
            DevEnvironmentPathSource(file: "/etc/paths", line: 2),
            nil,
        ])
    }
}
