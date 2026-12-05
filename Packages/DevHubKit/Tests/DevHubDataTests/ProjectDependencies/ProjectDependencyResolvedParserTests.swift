import DevHubDomain
import Foundation
import Testing
@testable import DevHubData

@Suite struct ProjectDependencyResolvedParserTests {
    @Test func readsFormatOne() throws {
        let file = try #require(ProjectDependencyResolvedParser.parse(Data(ProjectDependencyFixture.resolvedVersion1.utf8), path: "/p/Package.resolved"))

        #expect(file.format == 1)
        #expect(file.pins == [
            ProjectDependencyPin(identity: "sample-networking", name: "SampleNetworking", location: "https://github.com/example/sample-networking.git", kind: .remote, version: "5.4.2", branch: nil, revision: "1111111111111111111111111111111111111111"),
            ProjectDependencyPin(identity: "sample-design", name: "SampleDesign", location: "git@github.com:example/sample-design.git", kind: .remote, version: nil, branch: "main", revision: "2222222222222222222222222222222222222222"),
        ])
    }

    @Test func readsFormatTwo() throws {
        let file = try #require(ProjectDependencyResolvedParser.parse(Data(ProjectDependencyFixture.resolvedVersion2.utf8), path: "/p/Package.resolved"))

        #expect(file.format == 2)
        #expect(file.pins.map(\.identity) == ["sample-logging", "sample-pinned"])
        #expect(file.pins.map(\.version) == ["1.6.1", nil])
        #expect(file.pins.last?.revision == "4444444444444444444444444444444444444444")
    }

    @Test func readsFormatThreeWithARegistryAndALocalPackage() throws {
        let file = try #require(ProjectDependencyResolvedParser.parse(Data(ProjectDependencyFixture.resolvedVersion3.utf8), path: "/p/Package.resolved"))

        #expect(file.format == 3)
        #expect(file.pins.map(\.kind) == [.registry, .local])
        #expect(file.pins.map(\.identity) == ["example.sample-charts", "sharedkit"])
        #expect(file.pins.last?.branch == "develop")
    }

    @Test func refusesAFileThatIsNotAResolvedFile() {
        #expect(ProjectDependencyResolvedParser.parse(Data("{\"version\": 2}".utf8), path: "/p") == nil)
        #expect(ProjectDependencyResolvedParser.parse(Data("not json".utf8), path: "/p") == nil)
    }
}
