import DevHubDomain
import Foundation
import Testing
@testable import DevHubData

@Suite struct ProjectDependencyPodLockParserTests {
    private let lock = ProjectDependencyPodLockParser.parse(ProjectDependencyFixture.podfileLock, path: "/p/Podfile.lock")

    @Test func readsThePodsWithTheirVersionsAndDependencies() throws {
        let lock = try #require(lock)

        #expect(lock.pods.map(\.name) == ["SampleAnalytics", "SampleAnalytics/Core", "SampleUtilities", "SampleQuoted", "SampleBranch", "SampleLocal", "SampleTagged", "SamplePrivate"])
        #expect(lock.pods[0] == ProjectDependencyPod(name: "SampleAnalytics", version: "10.20.0", needs: [ProjectDependencyPodRequirement(name: "SampleAnalytics/Core", constraint: "= 10.20.0")]))
        #expect(lock.pods[1].needs == [ProjectDependencyPodRequirement(name: "SampleUtilities", constraint: "~> 7.11")])
        #expect(lock.pods[2].needs.isEmpty)
        #expect(lock.pods[3].version == "1.0.0-beta.1")
        #expect(lock.cocoaPodsVersion == "1.15.2")
    }

    @Test func readsTheDirectPodsWithTheirRules() throws {
        let lock = try #require(lock)

        #expect(lock.dependencies.map(\.name) == ["SampleAnalytics", "SampleBranch", "SampleLocal", "SampleTagged", "SamplePrivate", "SampleQuoted"])
        #expect(lock.dependencies[1].constraint == "from `https://github.com/example/sample-branch.git`, branch `main`")
        #expect(lock.dependencies[4].constraint == nil)
    }

    @Test func readsTheSourcesOfEveryKind() throws {
        let lock = try #require(lock)

        #expect(lock.specRepositories == ["SampleAnalytics": "trunk", "SampleUtilities": "trunk", "SampleQuoted": "trunk", "SamplePrivate": "https://github.com/example/specs.git"])
        #expect(lock.externalSources["SampleBranch"] == [":branch": "main", ":git": "https://github.com/example/sample-branch.git"])
        #expect(lock.externalSources["SampleLocal"] == [":path": "../SampleLocal"])
        #expect(lock.externalSources["SampleTagged"]?[":tag"] == "2.3.1")
        #expect(lock.checkoutOptions["SampleBranch"]?[":commit"] == "7777777")
    }

    @Test func refusesAFileWithoutPods() {
        #expect(ProjectDependencyPodLockParser.parse("COCOAPODS: 1.15.2\n", path: "/p") == nil)
    }
}
