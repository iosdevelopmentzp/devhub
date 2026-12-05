import DevHubDomain
import Foundation
import Testing

@Suite struct ProjectDependencyGraphPolicyTests {
    private typealias Fixture = ProjectDependencySnapshotFixture

    private func id(_ key: String) -> String {
        ProjectDependency.id(manager: .swiftPackages, key: key)
    }

    private func pod(_ key: String) -> String {
        ProjectDependency.id(manager: .cocoaPods, key: key)
    }

    @Test func theProjectFileTellsDirectAndTransitivePackages() {
        let graph = ProjectDependencyGraphPolicy.graph(Fixture.tree)

        #expect(graph.dependencies.map(\.name) == ["sample-a", "sample-b", "sample-c", "sample-d"])
        #expect(graph.dependencies.map(\.relation) == [.direct, .direct, .transitive, .transitive])
        #expect(graph.needs[id("sample-b")] == [id("sample-c"), id("sample-d")])
        #expect(graph.linksKnown == [.swiftPackages])
        #expect(graph.dependency(id("sample-a"))?.rule == .upToNextMajor("1.0.0"))
        #expect(graph.dependency(id("sample-a"))?.files == [Fixture.resolvedPath, Fixture.projectPath])
        #expect(graph.dependency(id("sample-a"))?.checkoutPath == "/dd/checkouts/sample-a")
        #expect(graph.dependency(id("sample-a"))?.source == .git("https://github.com/example/sample-a.git"))
    }

    @Test(arguments: [
        ("sample-a", 0),
        ("sample-c", 1),
        ("sample-d", 1),
    ])
    func depthIsTheShortestPath(key: String, depth: Int) {
        #expect(ProjectDependencyGraphPolicy.depth(of: id(key), in: ProjectDependencyGraphPolicy.graph(Fixture.tree)) == depth)
    }

    @Test func pathsLeadFromTheProjectToThePackageShortestFirst() {
        let paths = ProjectDependencyGraphPolicy.paths(to: id("sample-d"), in: ProjectDependencyGraphPolicy.graph(Fixture.tree), limit: ProjectDependencyGraphPolicy.pathLimit)

        #expect(paths == [
            [id("sample-b"), id("sample-d")],
            [id("sample-a"), id("sample-c"), id("sample-d")],
            [id("sample-b"), id("sample-c"), id("sample-d")],
        ])
    }

    @Test func theReportHoldsTheGraphTheFindingsAndThePaths() {
        let report = ProjectDependencyGraphPolicy.report(Fixture.tree)

        #expect(report.graph == ProjectDependencyGraphPolicy.graph(Fixture.tree))
        #expect(report.findings.isEmpty)
        #expect(report.parents[id("sample-d")] == [id("sample-b"), id("sample-c")])
        #expect(report.paths[id("sample-a")] == [[id("sample-a")]])
        #expect(report.paths[id("sample-d")]?.count == 3)
    }

    @Test func pathsStopAtTheLimit() {
        let paths = ProjectDependencyGraphPolicy.paths(to: id("sample-d"), in: ProjectDependencyGraphPolicy.graph(Fixture.tree), limit: 1)

        #expect(paths.count == 1)
    }

    @Test func parentsListWhoNeedsAPackage() {
        let parents = ProjectDependencyGraphPolicy.parents(in: ProjectDependencyGraphPolicy.graph(Fixture.tree))

        #expect(parents[id("sample-c")] == [id("sample-a"), id("sample-b")])
        #expect(parents[id("sample-a")] == nil)
    }

    @Test func withoutCheckoutsTheLinksAreNotKnown() {
        var snapshot = Fixture.tree
        snapshot.packageManifests = ["sample-a": ["sample-c"]]

        let graph = ProjectDependencyGraphPolicy.graph(snapshot)

        #expect(graph.linksKnown.isEmpty)
        #expect(graph.dependencies.map(\.relation) == [.direct, .direct, .transitive, .transitive])
    }

    @Test func aManifestThatIsNotUnderstoodMakesTheOthersUnknown() {
        var snapshot = Fixture.tree
        snapshot.requirementFiles = [Fixture.project([Fixture.requirement("sample-a")], isUnderstood: false)]

        let graph = ProjectDependencyGraphPolicy.graph(snapshot)

        #expect(graph.dependencies.map(\.relation) == [.direct, .unknown, .unknown, .unknown])
    }

    @Test func withoutARequirementFileTheLinksFindTheDirectPackages() {
        var snapshot = Fixture.tree
        snapshot.requirementFiles = []

        let graph = ProjectDependencyGraphPolicy.graph(snapshot)

        #expect(graph.dependencies.map(\.relation) == [.direct, .direct, .transitive, .transitive])
    }

    @Test func withoutRequirementsAndLinksNothingIsKnown() {
        let snapshot = ProjectDependencySnapshot(checkout: "/p", resolvedFiles: [Fixture.resolved([Fixture.pin("sample-a")])])

        #expect(ProjectDependencyGraphPolicy.graph(snapshot).dependencies.map(\.relation) == [.unknown])
    }

    @Test func aRequiredPackageWithoutAPinIsListedWithItsRule() {
        let snapshot = ProjectDependencySnapshot(checkout: "/p", requirementFiles: [Fixture.project([Fixture.requirement("sample-a", .branch("main"))])])

        let dependency = ProjectDependencyGraphPolicy.graph(snapshot).dependencies.first

        #expect(dependency?.version == nil)
        #expect(dependency?.rule == .branch("main"))
        #expect(dependency?.relation == .direct)
    }

    @Test func podsComeWithTheirLinksRulesAndSources() {
        let lock = Fixture.lock(
            pods: [
                ProjectDependencyPod(name: "SamplePod", version: "2.0.0", needs: [ProjectDependencyPodRequirement(name: "SampleCore/Base", constraint: "= 1.0.0")]),
                ProjectDependencyPod(name: "SampleCore/Base", version: "1.0.0", needs: []),
                ProjectDependencyPod(name: "SampleLocal", version: "0.1.0", needs: []),
            ],
            dependencies: [
                ProjectDependencyPodRequirement(name: "SamplePod", constraint: "~> 2.0"),
                ProjectDependencyPodRequirement(name: "SampleLocal", constraint: "from `../SampleLocal`"),
            ],
            externalSources: ["SampleLocal": [":path": "../SampleLocal"]]
        )
        let snapshot = ProjectDependencySnapshot(checkout: "/p", podLock: lock, podfilePath: "/p/Podfile", podfileTargets: [ProjectDependencyPodfileTarget(name: "App", pods: ["SamplePod"])])

        let graph = ProjectDependencyGraphPolicy.graph(snapshot)

        #expect(graph.dependencies.map(\.relation) == [.direct, .transitive, .direct])
        #expect(graph.needs[pod("samplepod")] == [pod("samplecore/base")])
        #expect(graph.linksKnown == [.cocoaPods])
        #expect(graph.dependency(pod("samplepod"))?.rule == .constraint("~> 2.0"))
        #expect(graph.dependency(pod("samplepod"))?.files == [Fixture.lockPath, "/p/Podfile"])
        #expect(graph.dependency(pod("samplecore/base"))?.source == .specRepository("trunk"))
        #expect(graph.dependency(pod("samplelocal"))?.source == .localPath("../SampleLocal"))
        #expect(graph.dependency(pod("samplelocal"))?.rule == .path("../SampleLocal"))
    }

    @Test(arguments: [
        (nil as String?, ProjectDependencyRule.any),
        ("~> 5.8", .constraint("~> 5.8")),
        ("from `../Local`", .path("../Local")),
        ("from `https://github.com/example/pod.git`, branch `main`", .branch("main")),
        ("from `https://github.com/example/pod.git`, tag `1.2.0`", .tag("1.2.0")),
        ("from `https://github.com/example/pod.git`, commit `abc123`", .revision("abc123")),
        ("from `https://github.com/example/pod.git`", .any),
    ])
    func readsTheRuleOfAPod(constraint: String?, rule: ProjectDependencyRule) {
        #expect(ProjectDependencyGraphPolicy.podRule(constraint) == rule)
    }
}
