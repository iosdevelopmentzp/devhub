import DevHubDomain
import Foundation
import Testing
@testable import DevHubData

@Suite struct ProjectDependencyXcodeProjectParserTests {
    @Test func readsTheRemoteAndLocalPackageReferences() throws {
        let file = try #require(ProjectDependencyXcodeProjectParser.parse(Data(ProjectDependencyFixture.projectFile.utf8), path: "/p/App.xcodeproj/project.pbxproj"))

        #expect(file.origin == .xcodeProject)
        #expect(file.isUnderstood)
        #expect(file.requirements == [
            ProjectDependencyRequirement(location: "../SharedKit", kind: .local, rule: .path("../SharedKit")),
            ProjectDependencyRequirement(location: "https://github.com/example/sample-branch", kind: .remote, rule: .branch("main")),
            ProjectDependencyRequirement(location: "https://github.com/example/sample-exact", kind: .remote, rule: .exact("1.2.3")),
            ProjectDependencyRequirement(location: "https://github.com/example/sample-minor", kind: .remote, rule: .upToNextMinor("0.4.0")),
            ProjectDependencyRequirement(location: "https://github.com/example/sample-networking.git", kind: .remote, rule: .upToNextMajor("5.0.0")),
            ProjectDependencyRequirement(location: "https://github.com/example/sample-range", kind: .remote, rule: .range("2.1.0", "3.0.0")),
            ProjectDependencyRequirement(location: "https://github.com/example/sample-revision", kind: .remote, rule: .revision("abc1234")),
        ])
    }

    @Test func refusesAFileThatIsNoProject() {
        #expect(ProjectDependencyXcodeProjectParser.parse(Data("{ broken".utf8), path: "/p") == nil)
    }
}
