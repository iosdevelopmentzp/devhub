import Testing
import DevHubDomain
@testable import DevHubData

@Suite struct DevEnvironmentShellLineParserTests {
    private let lines = DevEnvironmentShellLineParser.shellLines(HomebrewFixture.zprofile, home: "/Users/alex")

    @Test func onlyThePathAndSourceLinesAreKept() {
        #expect(lines.map(\.number) == [2, 6, 7, 9, 10, 11, 12, 13])
    }

    @Test func theBrewShellenvLineAddsTheTwoHomebrewFolders() {
        #expect(lines.first?.kind == .path(folders: ["/opt/homebrew/bin", "/opt/homebrew/sbin"]))
    }

    @Test func aPathAssignmentNamesItsFoldersWithTheHomeExpanded() {
        #expect(lines[1].kind == .path(folders: ["/Users/alex/.local/bin", "/usr/local/go/bin"]))
    }

    @Test func aPathArrayNamesItsFolders() {
        #expect(lines[2].kind == .path(folders: ["/Users/alex/bin", "/Users/alex/tools"]))
        #expect(lines[3].kind == .path(folders: ["/opt/example/bin"]))
    }

    @Test func aSourceLineNamesTheFile() {
        #expect(lines[4].kind == .source(file: "/Users/alex/.aliases"))
        #expect(lines[5].kind == .source(file: "/Users/alex/.cargo/env"))
    }

    @Test func aTokenOnAPathLineIsMaskedAndAPlainTokenLineIsLeftOut() {
        #expect(lines[6].text == "export PATH=$PATH:/opt/secret/bin API_TOKEN=•••")
        #expect(lines[6].kind == .path(folders: ["/opt/secret/bin"]))
        #expect(lines.contains { $0.text.contains("ghp_") } == false)
    }

    @Test func anInitOfAVersionManagerChangesThePath() {
        #expect(lines[7].kind == .path(folders: []))
    }

    @Test func aPathListNamesOneFolderPerLine() {
        let lines = DevEnvironmentShellLineParser.pathListLines("/usr/local/bin\n\n# note\n/usr/bin\n")

        #expect(lines == [
            DevEnvironmentShellLine(number: 1, text: "/usr/local/bin", kind: .path(folders: ["/usr/local/bin"])),
            DevEnvironmentShellLine(number: 4, text: "/usr/bin", kind: .path(folders: ["/usr/bin"])),
        ])
    }
}
