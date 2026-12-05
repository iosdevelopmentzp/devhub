import DevHubDomain
import DevHubUI
import Foundation
import Testing
@testable import DevHubPresentation

@Suite struct ProjectDependencyTextTests {
    private func dependency(source: ProjectDependencySource?, version: String? = "1.2.3", branch: String? = nil, revision: String? = nil, rule: ProjectDependencyRule? = nil) -> ProjectDependency {
        ProjectDependency(key: "sample", name: "sample", manager: .swiftPackages, version: version, branch: branch, revision: revision, rule: rule, source: source, relation: .direct, files: [], checkoutPath: nil, newestVersion: nil)
    }

    @Test func countsThePackagesAndTheDirectOnes() {
        #expect(ProjectDependencyText.counts(total: 14, direct: 6) == "14 packages · 6 direct")
        #expect(ProjectDependencyText.counts(total: 1, direct: 0) == "1 package")
        #expect(ProjectDependencyText.counts(total: 0, direct: 0) == "No packages")
    }

    @Test(arguments: [
        (ProjectDependencySource.git("git@github.com:example/app.git"), "github.com/example/app"),
        (.registry("example.charts"), "registry example.charts"),
        (.specRepository("trunk"), "CocoaPods trunk"),
        (.specRepository("https://github.com/example/specs.git"), "specs github.com/example/specs"),
        (.localPath("../Shared"), "local ../Shared"),
    ])
    func namesTheSource(source: ProjectDependencySource, text: String) {
        #expect(ProjectDependencyText.source(of: dependency(source: source)) == text)
    }

    @Test func addsTheBranchTheTagOrABareRevision() {
        #expect(ProjectDependencyText.source(of: dependency(source: .git("https://github.com/example/a"), version: nil, branch: "main")) == "github.com/example/a · branch main")
        #expect(ProjectDependencyText.source(of: dependency(source: .git("https://github.com/example/a"), rule: .tag("1.2.3"))) == "github.com/example/a · tag 1.2.3")
        #expect(ProjectDependencyText.source(of: dependency(source: .git("https://github.com/example/a"), version: nil, revision: "abcdef123456")) == "github.com/example/a · revision abcdef1")
        #expect(ProjectDependencyText.source(of: dependency(source: nil)) == "source not known")
    }

    @Test func theVersionFallsBackToTheBranchAndTheRevision() {
        #expect(ProjectDependencyText.version(of: dependency(source: nil)) == "1.2.3")
        #expect(ProjectDependencyText.version(of: dependency(source: nil, version: nil, branch: "main")) == "main")
        #expect(ProjectDependencyText.version(of: dependency(source: nil, version: nil, revision: "abcdef123456")) == "abcdef1")
        #expect(ProjectDependencyText.version(of: dependency(source: nil, version: nil)) == "no version")
        #expect(ProjectDependencyText.version(of: dependency(source: .localPath("../Shared"), version: nil)) == "local")
    }

    @Test(arguments: [
        (ProjectDependencyRule.upToNextMajor("5.0.0") as ProjectDependencyRule?, "from 5.0.0, up to the next major version"),
        (.upToNextMinor("0.4.0"), "from 0.4.0, up to the next minor version"),
        (.exact("1.2.3"), "exactly 1.2.3"),
        (.range("2.1.0", "3.0.0"), "from 2.1.0, below 3.0.0"),
        (.branch("main"), "branch main"),
        (.revision("abcdef123456"), "revision abcdef1"),
        (.tag("2.3.1"), "tag 2.3.1"),
        (.path("../Shared"), "local folder ../Shared"),
        (.constraint("~> 5.8"), "~> 5.8"),
        (.any, "any version"),
        (nil, "set by another package"),
    ])
    func describesTheRule(rule: ProjectDependencyRule?, text: String) {
        #expect(ProjectDependencyText.rule(rule) == text)
    }

    @Test func showsPathsInsideTheCheckoutShort() {
        #expect(ProjectDependencyText.displayPath("/p/app/Podfile.lock", checkout: "/p/app") == "Podfile.lock")
        #expect(ProjectDependencyText.displayPath("/other/Package.resolved", checkout: "/p/app") == "/other/Package.resolved")
    }

    @Test func theRelationTags() {
        #expect([ProjectDependencyRelation.direct, .transitive, .unknown].map { ProjectDependencyText.relationTag($0).text } == ["direct", "transitive", "not known"])
    }
}
