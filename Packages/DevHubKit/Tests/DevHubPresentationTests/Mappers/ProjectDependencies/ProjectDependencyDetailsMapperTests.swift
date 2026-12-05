import DevHubDomain
import DevHubUI
import Foundation
import Testing
@testable import DevHubPresentation

@Suite struct ProjectDependencyDetailsMapperTests {
    private typealias Fixture = ProjectDependencyReportFixture

    @Test func aDirectPackageShowsItsRuleFilesAndPath() throws {
        let model = try #require(ProjectDependencyDetailsMapper.model(for: Fixture.id("sample-a"), report: Fixture.report))

        #expect(model.facts.map(\.label) == ["Rule", "Resolved", "Revision", "Source"])
        #expect(model.facts.map(\.value) == ["from 1.0.0, up to the next major version", "1.0.0", "abcdef1234567890", "https://github.com/example/sample-a.git"])
        #expect(model.files == ["App.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved", "App.xcodeproj/project.pbxproj"])
        #expect(model.paths == ["Project › sample-a"])
        #expect(model.pathsNote == nil)
    }

    @Test func aTransitivePackageListsEveryPath() throws {
        let model = try #require(ProjectDependencyDetailsMapper.model(for: Fixture.id("sample-d"), report: Fixture.report))

        #expect(model.facts.first?.value == "set by another package")
        #expect(model.facts.map(\.label).contains("Branch"))
        #expect(model.paths == ["Project › sample-b › sample-d", "Project › sample-a › sample-c › sample-d", "Project › sample-b › sample-c › sample-d"])
    }

    @Test func withoutLinksThePathsAreNotKnown() throws {
        let model = try #require(ProjectDependencyDetailsMapper.model(for: Fixture.id("sample-c"), report: Fixture.withoutLinks))

        #expect(model.paths.isEmpty)
        #expect(model.pathsNote?.hasPrefix("Not known") == true)
    }

    @Test func aPodNamesItsTargets() throws {
        var snapshot = Fixture.withPods.snapshot
        snapshot.podfileTargets = [ProjectDependencyPodfileTarget(name: "App", pods: ["SamplePod"]), ProjectDependencyPodfileTarget(name: "", pods: ["SamplePod/Core"])]
        let report = ProjectDependencyGraphPolicy.report(snapshot)

        let model = try #require(ProjectDependencyDetailsMapper.model(for: Fixture.pod("samplepod"), report: report))

        #expect(model.facts.last == ProjectDependencyFact(label: "Targets", value: "App, every target", isMono: false))
        #expect(model.facts.contains(ProjectDependencyFact(label: "Source", value: "The central CocoaPods spec repository", isMono: false)))
    }

    @Test func anUnknownPackageHasNoDetails() {
        #expect(ProjectDependencyDetailsMapper.model(for: "swiftPackages:none", report: Fixture.report) == nil)
    }

    @Test func thePreviewHasPaths() {
        #expect(ProjectDependencyDetailsModel.preview.paths.isEmpty == false)
    }
}
