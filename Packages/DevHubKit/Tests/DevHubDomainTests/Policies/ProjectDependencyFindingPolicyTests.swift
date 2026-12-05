import DevHubDomain
import Foundation
import Testing

@Suite struct ProjectDependencyFindingPolicyTests {
    private typealias Fixture = ProjectDependencySnapshotFixture

    private func findings(_ snapshot: ProjectDependencySnapshot) -> [ProjectDependencyFinding] {
        ProjectDependencyFindingPolicy.findings(snapshot, graph: ProjectDependencyGraphPolicy.graph(snapshot))
    }

    private func id(_ key: String) -> String {
        ProjectDependency.id(manager: .swiftPackages, key: key)
    }

    @Test func aCleanProjectHasNoFindings() {
        #expect(findings(Fixture.tree).isEmpty)
    }

    @Test func thePodsOutOfSyncAskForPodInstall() {
        let lock = Fixture.lock(pods: [ProjectDependencyPod(name: "SamplePod", version: "1.0.0", needs: [])], dependencies: [])

        #expect(findings(ProjectDependencySnapshot(checkout: "/p", podLock: lock, podManifestState: .outOfSync)) == [.podsOutOfSync(lockFile: Fixture.lockPath)])
        #expect(findings(ProjectDependencySnapshot(checkout: "/p", podLock: lock, podManifestState: .notInstalled)) == [.podsNotInstalled(lockFile: Fixture.lockPath)])
        #expect(findings(ProjectDependencySnapshot(checkout: "/p", podLock: lock, podManifestState: .inSync)).isEmpty)
    }

    @Test func requiredPackagesWithoutAResolvedFile() {
        let snapshot = ProjectDependencySnapshot(checkout: "/p", requirementFiles: [Fixture.project([Fixture.requirement("sample-a")])])

        #expect(findings(snapshot) == [.noResolvedFile(requiredBy: Fixture.projectPath)])
    }

    @Test func onlyLocalPackagesNeedNoResolvedFile() {
        let local = ProjectDependencyRequirement(location: "../SharedKit", kind: .local, rule: .path("../SharedKit"))
        let snapshot = ProjectDependencySnapshot(checkout: "/p", requirementFiles: [Fixture.project([local])])

        #expect(findings(snapshot).isEmpty)
    }

    @Test func aLocalPathThatDoesNotExist() {
        let local = ProjectDependencyRequirement(location: "../SharedKit", kind: .local, rule: .path("../SharedKit"))
        let snapshot = ProjectDependencySnapshot(checkout: "/p", requirementFiles: [Fixture.project([local])], missingLocalPaths: ["../SharedKit"])

        #expect(findings(snapshot) == [.missingLocalPath(id: id("sharedkit"), name: "SharedKit", path: "../SharedKit")])
    }

    @Test func aPodVersionThatDoesNotFitTheRuleOfAnotherPod() {
        let lock = Fixture.lock(
            pods: [
                ProjectDependencyPod(name: "SamplePod", version: "1.0.0", needs: [ProjectDependencyPodRequirement(name: "SampleCore", constraint: "~> 7.11")]),
                ProjectDependencyPod(name: "SampleCore", version: "7.10.0", needs: []),
            ],
            dependencies: [ProjectDependencyPodRequirement(name: "SamplePod", constraint: nil)]
        )
        let snapshot = ProjectDependencySnapshot(checkout: "/p", podLock: lock, podManifestState: .inSync)

        #expect(findings(snapshot) == [.podVersionMismatch(id: ProjectDependency.id(manager: .cocoaPods, key: "samplecore"), name: "SampleCore", version: "7.10.0", neededBy: "SamplePod", rule: "~> 7.11")])
    }

    @Test func twoVersionsInTwoResolvedFiles() {
        var snapshot = Fixture.tree
        snapshot.resolvedFiles.append(Fixture.resolved([Fixture.pin("sample-a", "1.1.0")], path: "/p/Package.resolved"))

        #expect(findings(snapshot) == [.twoVersions(id: id("sample-a"), name: "sample-a", versions: ["1.0.0", "1.1.0"], files: [Fixture.resolvedPath, "/p/Package.resolved"])])
    }

    @Test func oneRepositoryUnderTwoAddresses() {
        var snapshot = Fixture.tree
        snapshot.requirementFiles = [Fixture.project([
            ProjectDependencyRequirement(location: "git@github.com:example/sample-a.git", kind: .remote, rule: .upToNextMajor("1.0.0")),
            Fixture.requirement("sample-b"),
        ])]

        #expect(findings(snapshot) == [.twoAddresses(id: id("sample-a"), name: "sample-a", addresses: ["https://github.com/example/sample-a.git", "git@github.com:example/sample-a.git"])])
    }

    @Test func oneLibraryThroughSwiftPackagesAndCocoaPods() {
        var snapshot = Fixture.tree
        snapshot.podLock = Fixture.lock(pods: [ProjectDependencyPod(name: "Sample-A/Core", version: "1.0.0", needs: [])], dependencies: [ProjectDependencyPodRequirement(name: "Sample-A/Core", constraint: nil)])
        snapshot.podManifestState = .inSync

        #expect(findings(snapshot) == [.inBothManagers(name: "sample-a", packageID: id("sample-a"), podID: ProjectDependency.id(manager: .cocoaPods, key: "sample-a/core"))])
    }

    @Test func aBranchAndABareRevision() {
        let snapshot = ProjectDependencySnapshot(
            checkout: "/p",
            resolvedFiles: [Fixture.resolved([Fixture.pin("sample-a", nil, branch: "main"), Fixture.pin("sample-b", nil, revision: "abc1234def")])],
            requirementFiles: [Fixture.project([Fixture.requirement("sample-a", .branch("main")), Fixture.requirement("sample-b", .revision("abc1234def"))])]
        )

        #expect(findings(snapshot) == [
            .followsBranch(id: id("sample-a"), name: "sample-a", branch: "main"),
            .bareRevision(id: id("sample-b"), name: "sample-b", revision: "abc1234def"),
        ])
    }

    @Test func aFindingNamesItsPackages() {
        #expect(ProjectDependencyFinding.inBothManagers(name: "a", packageID: "p", podID: "c").dependencyIDs == ["p", "c"])
        #expect(ProjectDependencyFinding.podsOutOfSync(lockFile: "x").dependencyIDs.isEmpty)
    }
}
