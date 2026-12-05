import DevHubDomain
import DevHubUI
import Foundation
import Testing
@testable import DevHubPresentation

@Suite struct ProjectDependencyRowMapperTests {
    private typealias Fixture = ProjectDependencyReportFixture

    private func rows(
        _ report: ProjectDependencyReport = Fixture.report,
        mode: ProjectDependencyViewMode = .tree,
        manager: ProjectDependencyManagerFilter = .all,
        query: String = "",
        expanded: Set<String> = [],
        selectedID: String? = nil
    ) -> [ProjectDependencySectionModel] {
        ProjectDependencyRowMapper.sections(report: report, mode: mode, manager: manager, query: query, expanded: expanded, selectedID: selectedID)
    }

    private func rowID(_ keys: String...) -> String {
        keys.map(Fixture.id).joined(separator: ProjectDependencyRowMapper.rowIDSeparator)
    }

    @Test func theTreeStartsWithTheDirectPackagesClosed() {
        let sections = rows()

        #expect(sections.count == 1)
        #expect(sections[0].title == nil)
        #expect(sections[0].detail == "4")
        #expect(sections[0].rows.map(\.name) == ["sample-a", "sample-b"])
        #expect(sections[0].rows.map(\.isExpandable) == [true, true])
        #expect(sections[0].rows.map(\.isExpanded) == [false, false])
        #expect(sections[0].rows.map(\.relation.text) == ["direct", "direct"])
    }

    @Test func anOpenRowShowsThePackagesItNeeds() {
        let sections = rows(expanded: [rowID("sample-b")])

        #expect(sections[0].rows.map(\.id) == [rowID("sample-a"), rowID("sample-b"), rowID("sample-b", "sample-c"), rowID("sample-b", "sample-d")])
        #expect(sections[0].rows.map(\.depth) == [0, 0, 1, 1])
        #expect(sections[0].rows[2].relation.text == "transitive")
    }

    @Test func aPackageUnderSeveralParentsSaysSo() {
        let rowsByName = Dictionary(rows(expanded: [rowID("sample-b")])[0].rows.map { ($0.name, $0) }, uniquingKeysWith: { first, _ in first })

        #expect(rowsByName["sample-c"]?.alsoUnder?.text == "also under 1")
        #expect(rowsByName["sample-c"]?.alsoUnder?.hint == "Needed by: sample-a, sample-b")
        #expect(rowsByName["sample-d"]?.alsoUnder?.text == "also under 1")
        #expect(rowsByName["sample-a"]?.alsoUnder == nil)
    }

    @Test func theFilterOpensTheWayToAMatch() {
        let sections = rows(query: "sample-d")

        #expect(sections[0].rows.map(\.id) == [rowID("sample-a"), rowID("sample-a", "sample-c"), rowID("sample-a", "sample-c", "sample-d"), rowID("sample-b"), rowID("sample-b", "sample-c"), rowID("sample-b", "sample-c", "sample-d"), rowID("sample-b", "sample-d")])
    }

    @Test func aFilterWithoutAMatchGivesNoSection() {
        #expect(rows(query: "nothing").isEmpty)
        #expect(rows(mode: .list, query: "nothing").isEmpty)
    }

    @Test func withoutLinksThePackagesAreAFlatListInTwoGroups() {
        let sections = rows(Fixture.withoutLinks)

        #expect(sections.map(\.title) == ["Direct", "Transitive"])
        #expect(sections.map(\.detail) == ["2", "2"])
        #expect(sections[1].rows.map(\.name) == ["sample-c", "sample-d"])
        #expect(sections[1].rows.allSatisfy { $0.isExpandable == false })
    }

    @Test func theListShowsEveryPackageOnceWithWhoUsesIt() {
        let sections = rows(mode: .list)

        #expect(sections.count == 1)
        #expect(sections[0].rows.map(\.name) == ["sample-a", "sample-b", "sample-c", "sample-d"])
        #expect(sections[0].rows.map(\.usedBy) == ["used by the project", "used by the project", "used by sample-a", "used by sample-b"])
        #expect(sections[0].rows.map(\.id) == [Fixture.id("sample-a"), Fixture.id("sample-b"), Fixture.id("sample-c"), Fixture.id("sample-d")])
    }

    @Test func bothManagersGetTheirOwnSectionAndTheFilterPicksOne() {
        #expect(rows(Fixture.withPods).map(\.title) == ["Swift packages", "CocoaPods"])
        #expect(rows(Fixture.withPods, manager: .cocoaPods).map(\.title) == [nil])
        #expect(rows(Fixture.withPods, manager: .cocoaPods)[0].rows.map(\.name) == ["SamplePod"])
        #expect(rows(Fixture.withPods, mode: .list, manager: .swiftPackages)[0].rows.count == 4)
    }

    @Test func aRowCarriesItsVersionSourceAndActions() throws {
        let row = try #require(rows()[0].rows.first)

        #expect(row.version == "1.0.0")
        #expect(row.source == "github.com/example/sample-a")
        #expect(row.sourceHint == "https://github.com/example/sample-a.git")
        #expect(row.nameAndVersion == "sample-a 1.0.0")
        #expect(row.address == "https://github.com/example/sample-a.git")
        #expect(row.repositoryURL?.absoluteString == "https://github.com/example/sample-a")
        #expect(row.finderPath == "/dd/checkouts/sample-a")
    }

    @Test func aFindingPutsAnAttentionTagOnItsPackage() throws {
        let row = try #require(rows(mode: .list)[0].rows.first { $0.name == "sample-d" })

        #expect(row.attention?.text == "branch")
        #expect(row.version == "main")
        #expect(row.source == "github.com/example/sample-d · branch main")
    }

    @Test func theSelectedRowIsMarked() {
        let sections = rows(selectedID: rowID("sample-b"))

        #expect(sections[0].rows.map(\.isSelected) == [false, true])
    }

    @Test func thePathTextStartsAtTheProject() {
        #expect(ProjectDependencyRowMapper.pathText([Fixture.id("sample-a"), Fixture.id("sample-c")], report: Fixture.report) == "Project › sample-a › sample-c")
    }

    @Test func theFilterReadsNameVersionAndSource() throws {
        let dependency = try #require(Fixture.report.graph.dependency(Fixture.id("sample-c")))

        #expect(ProjectDependencyRowMapper.matches(dependency, query: "2.1"))
        #expect(ProjectDependencyRowMapper.matches(dependency, query: "example SAMPLE-C"))
        #expect(ProjectDependencyRowMapper.matches(dependency, query: "sample-a") == false)
    }

    @Test func thePreviewIsATreeRow() {
        #expect(ProjectDependencyRowModel.preview.isExpandable)
    }
}
