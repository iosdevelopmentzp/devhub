import Testing
import DevHubDomain
import DevHubUI
@testable import DevHubPresentation

@MainActor
@Suite struct DevEnvironmentPathRowMapperTests {
    @Test func aGoodFolderShowsItsCommandsAndItsSource() {
        let row = DevEnvironmentPathRowMapper.row(DevEnvironmentPathEntry(number: 1, path: "/opt/homebrew/bin", status: .ok, commandCount: 214, source: DevEnvironmentPathSource(file: "/Users/alex/.zprofile", line: 3)), home: "/Users/alex")

        #expect(row.number == "1")
        #expect(row.status == TagModel("OK", tint: .green))
        #expect(row.commands == "214 commands")
        #expect(row.source == "added by ~/.zprofile, line 3")
    }

    @Test(arguments: [
        (DevEnvironmentPathEntry.Status.missing, "Missing"),
        (.twice(firstNumber: 1), "Twice"),
        (.notFolder, "Not a folder"),
        (.empty, "Empty"),
    ])
    func aBadFolderShowsItsStatusAndNoCount(status: DevEnvironmentPathEntry.Status, text: String) {
        let row = DevEnvironmentPathRowMapper.row(DevEnvironmentPathEntry(number: 2, path: status == .empty ? "" : "/x", status: status, commandCount: 0, source: nil), home: "/Users/alex")

        #expect(row.status.text == text)
        #expect(row.status.tint == .orange)
        #expect(row.commands == nil)
    }

    @Test func anEmptyEntryHasAVisibleName() {
        let row = DevEnvironmentPathRowMapper.row(DevEnvironmentPathEntry(number: 2, path: "", status: .empty, commandCount: 0, source: nil), home: "/Users/alex")

        #expect(row.path == "(empty)")
        #expect(DevEnvironmentPathRowModel.preview.number == "1")
    }
}
