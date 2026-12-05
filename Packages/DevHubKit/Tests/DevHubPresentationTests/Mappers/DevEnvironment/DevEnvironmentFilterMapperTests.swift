import Testing
import DevHubDomain
@testable import DevHubPresentation

@MainActor
@Suite struct DevEnvironmentFilterMapperTests {
    private let sections = [
        DevEnvironmentToolSectionModel(id: .languages, title: "Languages", rows: [.preview]),
        DevEnvironmentToolSectionModel(id: .other, title: "Other", rows: [
            DevEnvironmentToolRowModel(id: "brew", name: "brew", version: "4.6.3", isMissing: false, origin: nil, path: "/opt/homebrew/bin/brew", fullPath: "/opt/homebrew/bin/brew", notes: [], searchText: "brew /opt/homebrew/bin/brew"),
        ]),
    ]

    @Test func noFilterKeepsEverything() {
        #expect(DevEnvironmentFilterMapper.sections(sections, query: "  ") == sections)
        #expect(DevEnvironmentFilterMapper.sections(nil, query: "x") == nil)
    }

    @Test func aFilterKeepsTheMatchingRowsAndDropsEmptyGroups() {
        let filtered = DevEnvironmentFilterMapper.sections(sections, query: "BIN/BREW")

        #expect(filtered?.map(\.title) == ["Other"])
        #expect(DevEnvironmentFilterMapper.sections(sections, query: "homebrew")?.flatMap(\.rows).map(\.name) == ["python3", "brew"])
    }

    @Test func aFilterMatchesFoldersAndPackages() {
        #expect(DevEnvironmentFilterMapper.pathRows([.preview], query: "usr")?.isEmpty == true)
        #expect(DevEnvironmentFilterMapper.pathRows([.preview], query: "homebrew") == [.preview])
        #expect(DevEnvironmentFilterMapper.matches(.preview, query: "github"))
        #expect(DevEnvironmentFilterMapper.matches(.preview, query: "node") == false)
        #expect(DevEnvironmentFilterMapper.matches(.preview, query: ""))
    }
}
